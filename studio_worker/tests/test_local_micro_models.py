"""Unit tests for Phase 2 local micro-models (no network or model downloads required)."""

from __future__ import annotations

import io
import json
import wave
from pathlib import Path
from typing import Any
from unittest.mock import patch

import numpy as np
from PIL import Image, ImageDraw
from studio_worker.adapters.llm_router import ModelRouter
from studio_worker.adapters.local_models import (
    LocalModelRegistry,
    _load_audio_16k_mono,
    _prepare_e5_texts,
    parse_local_spec,
    preprocess_math_image,
)
from studio_worker.adapters.supabase_client import SupabaseSyncClient
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.adapters.vector_index import (
    cosine_similarity,
    find_best_duplicate,
    find_best_interleaving_bridge,
)
from studio_worker.config import load_models_config
from studio_worker.services.local_engine import distill_flashcards_locally
from studio_worker.services.pencil import recognize_handwritten_math
from studio_worker.services.semantic_search import reindex_all_notebooks


def _make_png_bytes(img: Image.Image) -> bytes:
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return buf.getvalue()


def test_e5_prefixing_and_local_spec_parsing() -> None:
    backend, model_id = parse_local_spec("local/fastembed/intfloat/multilingual-e5-small")
    assert backend == "fastembed"
    assert model_id == "intfloat/multilingual-e5-small"

    assert _prepare_e5_texts(["Ley de Gauss", "query: ya prefijado"], "intfloat/multilingual-e5-small", is_query=True) == [
        "query: Ley de Gauss",
        "query: ya prefijado",
    ]
    assert _prepare_e5_texts(["Flujo eléctrico", "passage: ya prefijado"], "intfloat/multilingual-e5-small", is_query=False) == [
        "passage: Flujo eléctrico",
        "passage: ya prefijado",
    ]
    assert _prepare_e5_texts(["Ley de Gauss"], "BAAI/bge-small-en-v1.5", is_query=True) == ["Ley de Gauss"]


def test_vector_index_dimension_mismatch_safety() -> None:
    v384 = [0.0] * 384
    v384[0] = 1.0
    v768 = [0.0] * 768
    v768[0] = 1.0

    assert cosine_similarity(np.asarray(v384, dtype=np.float32), np.asarray(v768, dtype=np.float32)) == 0.0
    assert cosine_similarity(np.asarray([], dtype=np.float32), np.asarray([], dtype=np.float32)) == 0.0

    candidates = [
        {"id": "c_768", "notebook_id": "nb1", "page_id": "p1", "embedding_json": json.dumps(v768)},
        {"id": "c_2d", "notebook_id": "nb1", "page_id": "p2", "embedding_json": json.dumps([1.0, 0.0])},
        {"id": "c_bad", "notebook_id": "nb1", "page_id": "p3", "embedding_json": "{not json"},
    ]
    assert find_best_duplicate(v384, candidates, threshold=0.5) is None
    assert find_best_interleaving_bridge(v384, candidates, exclude_notebook_id="nb0", min_sim=0.1, max_sim=1.0) is None

    # Adding a matching 384d row returns only the compatible row.
    v384_match = [0.0] * 384
    v384_match[0] = 0.99
    v384_match[1] = 0.141
    candidates.append(
        {"id": "c_384", "notebook_id": "nb2", "page_id": "p4", "embedding_json": json.dumps(v384_match)}
    )
    dup = find_best_duplicate(v384, candidates, threshold=0.90)
    assert dup is not None and dup["id"] == "c_384"

    v384_bridge = [0.0] * 384
    v384_bridge[0] = 0.80
    v384_bridge[1] = 0.60
    bridge = find_best_interleaving_bridge(
        v384,
        [{"id": "c_b", "notebook_id": "nb2", "page_id": "p5", "embedding_json": json.dumps(v384_bridge)}],
        exclude_notebook_id="nb1",
        min_sim=0.75,
        max_sim=0.89,
    )
    assert bridge is not None and bridge["id"] == "c_b"


def test_supabase_format_pgvector_guards_dimension() -> None:
    vec_768 = [0.1] * 768
    vec_384 = [0.1] * 384
    formatted = SupabaseSyncClient._format_pgvector(json.dumps(vec_768))
    assert formatted is not None and formatted.startswith("[") and formatted.endswith("]")
    assert len(formatted.split(",")) == 768

    assert SupabaseSyncClient._format_pgvector(json.dumps(vec_384)) is None
    assert SupabaseSyncClient._format_pgvector(json.dumps([1.0, 0.0])) is None
    assert SupabaseSyncClient._format_pgvector("[]") is None
    assert SupabaseSyncClient._format_pgvector("invalid-json") is None


def test_preprocess_math_image_light_dark_and_transparent() -> None:
    # 1. Light canvas with dark ink
    light = Image.new("RGB", (240, 100), (251, 248, 241))
    d_light = ImageDraw.Draw(light)
    d_light.line((40, 50, 200, 50), fill=(20, 18, 16), width=5)
    t_light = preprocess_math_image(_make_png_bytes(light))
    assert t_light.shape == (1, 3, 384, 384)
    assert t_light.dtype == np.float32
    assert float(t_light.min()) >= -1.0 and float(t_light.max()) <= 1.0
    # Background corners should be bright white (~ +1.0)
    assert float(t_light[0, 0, 0, 0]) > 0.9

    # 2. Dark mode canvas (Tinta Oscura #141210 with cream ink #F3EDE2) -> auto-inverted
    dark = Image.new("RGB", (240, 100), (20, 18, 16))
    d_dark = ImageDraw.Draw(dark)
    d_dark.line((40, 50, 200, 50), fill=(243, 237, 226), width=5)
    t_dark = preprocess_math_image(_make_png_bytes(dark))
    assert t_dark.shape == (1, 3, 384, 384)
    assert float(t_dark[0, 0, 0, 0]) > 0.9
    # Center stroke should now be dark ink (< -0.3)
    assert float(t_dark.min()) < -0.3

    # 3. Transparent PNG with light ink (e.g. exported Apple Pencil layer)
    trans = Image.new("RGBA", (240, 100), (0, 0, 0, 0))
    d_trans = ImageDraw.Draw(trans)
    d_trans.line((50, 50, 190, 50), fill=(245, 245, 245, 255), width=6)
    t_trans = preprocess_math_image(_make_png_bytes(trans))
    assert t_trans.shape == (1, 3, 384, 384)
    assert float(t_trans[0, 0, 0, 0]) > 0.9
    assert float(t_trans.min()) < -0.3


def test_local_model_registry_lazy_load_ttl_and_unload() -> None:
    class _FakeSlot:
        def __init__(self, name: str) -> None:
            self.model_id = name
            self.unloaded = False
            self.is_loaded = True

        def unload(self) -> None:
            self.unloaded = True
            self.is_loaded = False

    reg = LocalModelRegistry(ttl_seconds=60.0)
    assert reg.status()["embeddings"]["loaded"] is False
    assert reg.status()["math_ocr"]["loaded"] is False
    assert reg.status()["whisper"]["loaded"] is False

    fake_emb = _FakeSlot("m-emb")
    fake_ocr = _FakeSlot("m-ocr")
    fake_wh = _FakeSlot("m-wh")
    reg._embeddings = fake_emb  # type: ignore[assignment]
    reg._math_ocr = fake_ocr  # type: ignore[assignment]
    reg._whisper = fake_wh  # type: ignore[assignment]
    reg._last_used = {"embeddings": 10.0, "math_ocr": 20.0, "whisper": 100.0}

    evicted = reg.evict_idle(now=85.0)
    assert evicted == ["embeddings", "math_ocr"]
    assert fake_emb.unloaded and fake_ocr.unloaded and not fake_wh.unloaded
    assert reg.status()["whisper"]["loaded"] is True

    unloaded = reg.unload_all()
    assert unloaded == ["whisper"]
    assert fake_wh.unloaded
    assert reg.status()["whisper"]["loaded"] is False


def test_model_router_dispatches_all_local_backends(tmp_path: Path) -> None:
    cfg = load_models_config()
    router = ModelRouter(models_cfg=cfg)
    assert router.has_ready_model("math_ocr")
    assert router.has_ready_model("speech_to_text")
    assert router.has_ready_model("embeddings")

    fake_img = tmp_path / "eq.png"
    fake_img.write_bytes(b"png")
    fake_audio = tmp_path / "voice.wav"
    fake_audio.write_bytes(b"wav")

    reg = LocalModelRegistry(ttl_seconds=0.0)
    with (
        patch("studio_worker.adapters.llm_router.get_local_registry", return_value=reg),
        patch.object(reg, "embed_texts", return_value=[[0.5, 0.5]]) as m_emb,
        patch.object(reg, "recognize_math", return_value={"latex": "E=mc^2", "confidence": 0.94}) as m_ocr,
        patch.object(reg, "transcribe_audio", return_value="El Hamiltoniano es hermítico") as m_wh,
    ):
        assert router.embed_texts(["hola"]) == [[0.5, 0.5]]
        m_emb.assert_called_once_with(
            ["hola"],
            model_id="intfloat/multilingual-e5-small",
            is_query=False,
        )

        assert router.embed_query("consulta") == [0.5, 0.5]
        assert m_emb.call_args.kwargs["is_query"] is True

        ocr_res = router.inspect_image_json("math_ocr", fake_img, "", "")
        assert ocr_res == {"latex": "E=mc^2", "confidence": 0.94}
        m_ocr.assert_called_once()

        tr = router.transcribe_audio(fake_audio, glossary_terms=["Hamiltoniano"])
        assert tr == "El Hamiltoniano es hermítico"
        m_wh.assert_called_once()


def test_pencil_prefers_math_ocr_and_falls_back_to_vision_realtime(tmp_path: Path) -> None:
    img = tmp_path / "f.png"
    img.write_bytes(b"fake")

    class _BothReadyRouter:
        def __init__(self, fail_math_ocr: bool = False) -> None:
            self.fail_math_ocr = fail_math_ocr
            self.calls: list[str] = []

        def has_ready_model(self, role: str) -> bool:
            return role in ("math_ocr", "vision_realtime")

        def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
            return {}

        def inspect_image_json(
            self, role: str, image_path: Path, system_prompt: str, user_prompt: str
        ) -> dict[str, Any]:
            self.calls.append(role)
            if role == "math_ocr" and self.fail_math_ocr:
                raise RuntimeError("onnx failed")
            return {"latex": r"\nabla \cdot E = \rho", "confidence": 0.91}

        def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
            return ""

        def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
            return []

    r_ok = _BothReadyRouter(fail_math_ocr=False)
    res_ok = recognize_handwritten_math(img, r_ok)
    assert r_ok.calls == ["math_ocr"]
    assert res_ok["display_latex"] == r"$$\nabla \cdot E = \rho$$"

    r_fb = _BothReadyRouter(fail_math_ocr=True)
    res_fb = recognize_handwritten_math(img, r_fb)
    assert r_fb.calls == ["math_ocr", "vision_realtime"]
    assert res_fb["latex"] == r"\nabla \cdot E = \rho"


def test_distill_flashcards_locally_uses_embed_fn_for_dedup_and_bridge() -> None:
    corpus = """
# Electromagnetismo

> **Teorema (Gauss):** El flujo eléctrico neto a través de una superficie cerrada es proporcional a la carga encerrada.

> **Definición:** Flujo eléctrico neto en una superficie cerrada proporcional a la carga interior.

$$
\\nabla \\cdot E = \\frac{\\rho}{\\varepsilon_0}
$$
"""

    def _fake_embed(texts: list[str]) -> list[list[float]]:
        vecs: list[list[float]] = []
        for t in texts:
            low = t.lower()
            if "divergencia" in low:
                # Cosine similarity ~0.82 with [1.0, 0.0] -> lands in semantic_bridge band!
                vecs.append([0.82, 0.5724])
            elif "arbol" in low:
                vecs.append([0.0, 1.0])
            elif "flujo" in low or "gauss" in low or "nabla" in low:
                vecs.append([1.0, 0.0])
            else:
                vecs.append([0.3, 0.95])
        return vecs

    existing_concepts = [
        {
            "notebook_id": "nb-calc",
            "notebook_title": "Cálculo Vectorial",
            "title": "Teorema de Divergencia",
            "summary_latex": "Integral de divergencia en volumen.",
            "embedding_json": json.dumps([0.82, 0.5724]),
        },
        {
            "notebook_id": "nb-cs",
            "notebook_title": "Estructuras de Datos",
            "title": "Árbol binario",
            "summary_latex": "Estructura jerárquica de nodos.",
            "embedding_json": json.dumps([0.0, 1.0]),
        },
    ]

    res = distill_flashcards_locally(
        title="Electromagnetismo",
        subject_area="physics",
        corpus=corpus,
        language="es",
        max_cards=4,
        notebook_id="nb-em",
        existing_concepts=existing_concepts,
        embed_fn=_fake_embed,
    )
    cards = res["cards"]
    # Duplicate pair sharing [1.0, 0.0] should collapse into a single card, leaving room for bridge.
    bridge_cards = [c for c in cards if c["archetype"] == "semantic_bridge"]
    assert len(bridge_cards) == 1
    assert "Divergencia" in bridge_cards[0]["title"]


def test_reindex_all_notebooks_updates_pages_and_concepts(tmp_path: Path) -> None:
    vault = VaultRepository(tmp_path / "vault")
    try:
        nb_id = vault.upsert_notebook("studio", "nb://1", "Cuántica", "physics", "es")
        page_id = vault.upsert_note_page(
            notebook_id=nb_id,
            page_index=0,
            external_page_id="p0",
            content_hash="h0",
            stroke_count=5,
            ocr_markdown="Operador Hamiltoniano hermítico",
        )
        c_id = vault.insert_concept(
            notebook_id=nb_id,
            page_id=page_id,
            title="Hamiltoniano",
            subject_area="physics",
            language="es",
            summary_latex="H = H^\\dagger",
            importance_score=0.9,
            embedding=[1.0, 0.0],  # stale 2d embedding
        )

        class _EmbedRouter:
            def has_ready_model(self, role: str) -> bool:
                return role == "embeddings"

            def complete_json(self, role: str, system_prompt: str, user_prompt: str) -> dict[str, Any]:
                return {}

            def inspect_image_json(
                self, role: str, image_path: Path, system_prompt: str, user_prompt: str
            ) -> dict[str, Any]:
                return {}

            def transcribe_audio(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
                return ""

            def embed_texts(self, texts: list[str], role: str = "embeddings") -> list[list[float]]:
                return [[0.25] * 384 for _ in texts]

        summary = reindex_all_notebooks(vault=vault, router=_EmbedRouter())
        assert summary["pages_scanned"] == 1
        assert summary["embeddings_computed"] == 1
        assert summary["concepts_scanned"] == 1
        assert summary["concept_embeddings_computed"] == 1

        concepts = vault.list_concepts_for_notebook(nb_id)
        match = next(c for c in concepts if c["id"] == c_id)
        emb = json.loads(str(match["embedding_json"]))
        assert len(emb) == 384
    finally:
        vault.close()


def test_load_audio_16k_mono_reads_pcm16_wav_without_ffmpeg(tmp_path: Path) -> None:
    wav_path = tmp_path / "sample.wav"
    samples = np.array([0, 16384, -16384, 32767, -32768], dtype=np.int16)
    with wave.open(str(wav_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(16000)
        wf.writeframes(samples.tobytes())

    loaded = _load_audio_16k_mono(wav_path)
    assert isinstance(loaded, np.ndarray)
    assert loaded.dtype == np.float32
    assert loaded.shape == (5,)
    assert float(loaded.min()) >= -1.0 and float(loaded.max()) <= 1.0
    assert abs(float(loaded[1]) - 0.5) < 1e-3
    assert abs(float(loaded[2]) + 0.5) < 1e-3


def test_local_model_registry_hybrid_mutual_exclusion_and_inflight(tmp_path: Path) -> None:
    class _StubEmb:
        def __init__(self, model_id: str) -> None:
            self.model_id = model_id
            self.unloaded = False
            self.is_loaded = True

        def embed(self, texts: list[str], *, is_query: bool = False) -> list[list[float]]:
            return [[0.1, 0.2] for _ in texts]

        def unload(self) -> None:
            self.unloaded = True
            self.is_loaded = False

    class _StubOcr:
        def __init__(self, model_id: str) -> None:
            self.model_id = model_id
            self.unloaded = False
            self.is_loaded = True

        def recognize(self, image_source: Path | bytes) -> dict[str, Any]:
            return {"latex": "x^2", "confidence": 0.99}

        def unload(self) -> None:
            self.unloaded = True
            self.is_loaded = False

    class _StubWhisper:
        def __init__(self, model_id: str) -> None:
            self.model_id = model_id
            self.unloaded = False
            self.is_loaded = True

        def transcribe(self, audio_path: Path, glossary_terms: list[str] | None = None) -> str:
            return "hola mundo"

        def unload(self) -> None:
            self.unloaded = True
            self.is_loaded = False

    reg = LocalModelRegistry(ttl_seconds=240.0)
    wav = tmp_path / "a.wav"
    wav.write_bytes(b"wav")
    img = tmp_path / "f.png"
    img.write_bytes(b"png")

    with (
        patch("studio_worker.adapters.local_models.LocalEmbeddingEngine", _StubEmb),
        patch("studio_worker.adapters.local_models.LocalMathOcrEngine", _StubOcr),
        patch("studio_worker.adapters.local_models.LocalWhisperEngine", _StubWhisper),
    ):
        # Hybrid mode: embeddings + math_ocr may coexist.
        reg.embed_texts(["Gauss"])
        reg.recognize_math(img)
        st = reg.status()
        assert st["embeddings"]["loaded"] is True
        assert st["math_ocr"]["loaded"] is True
        assert set(st["loaded_slots"]) == {"embeddings", "math_ocr"}

        # Loading whisper proactively evicts BOTH embeddings and math_ocr.
        old_emb = reg._embeddings
        old_ocr = reg._math_ocr
        assert reg.transcribe_audio(wav) == "hola mundo"
        assert old_emb is not None and old_emb.unloaded is True  # type: ignore[attr-defined]
        assert old_ocr is not None and old_ocr.unloaded is True  # type: ignore[attr-defined]
        assert reg.status()["loaded_slots"] == ["whisper"]

        # Loading math_ocr proactively evicts whisper.
        old_wh = reg._whisper
        assert reg.recognize_math(img)["latex"] == "x^2"
        assert old_wh is not None and old_wh.unloaded is True  # type: ignore[attr-defined]
        assert reg.status()["loaded_slots"] == ["math_ocr"]

        # Loading embeddings while whisper is loaded evicts whisper.
        reg.transcribe_audio(wav)
        old_wh2 = reg._whisper
        reg.embed_texts(["Stokes"])
        assert old_wh2 is not None and old_wh2.unloaded is True  # type: ignore[attr-defined]
        assert reg.status()["loaded_slots"] == ["embeddings"]

        # In-flight protection prevents unload_slot / evict_idle from freeing active slot.
        reg._in_flight["embeddings"] = 1
        assert reg.unload_slot("embeddings") == []
        assert reg.status()["embeddings"]["loaded"] is True
        reg._in_flight["embeddings"] = 0
        assert reg.unload_slot("embeddings") == ["embeddings"]
        assert reg.status()["loaded_slots"] == []
        assert isinstance(reg.status()["rss_mb"], float)

        # Strict exclusive mode: math_ocr evicts embeddings too.
        with patch.dict("os.environ", {"KANDLY_EXCLUSIVE_MODELS": "1"}):
            reg.embed_texts(["Hamilton"])
            emb_strict = reg._embeddings
            reg.recognize_math(img)
            assert emb_strict is not None and emb_strict.unloaded is True  # type: ignore[attr-defined]
            assert reg.status()["loaded_slots"] == ["math_ocr"]


