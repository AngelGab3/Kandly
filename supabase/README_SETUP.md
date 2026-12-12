# Guía Rápida para Activar Supabase (Backend 24/7 Gratis)

Cuando quieras activar la nube 24/7 para repasar desde tu iPad aunque tu Mac esté apagada:

## 1. Crear el proyecto gratuito en Supabase
1. Entra a [supabase.com](https://supabase.com) y crea un proyecto nuevo en el plan **Free**.
2. En **SQL Editor**, abre el archivo [0001_initial_schema.sql](migrations/0001_initial_schema.sql), pega todo su contenido y presiona **Run**. Esto crea las 7 tablas, `pgvector` con índice HNSW, el bucket privado `card-graphics` y las políticas RLS.

## 2. Crear tu usuario y copiar credenciales
1. En **Authentication → Users**, crea tu cuenta personal (email + contraseña) y copia tu **`User UID`**.
2. En **Project Settings → API**, copia:
   - `Project URL` → `SUPABASE_URL`
   - `anon public` → `SUPABASE_ANON_KEY`
   - `service_role` → `SUPABASE_SERVICE_ROLE_KEY` (solo para tu Mac, jamás en la app móvil)
3. Guarda esas 4 variables en `/Users/vero/Documents/My_notes/.env` (usando `.env.example` como guía).

## 3. Desplegar las Edge Functions (`evaluate-answer` y `pencil-to-latex`)
Si instalas la CLI oficial (`brew install supabase/tap/supabase`):
```bash
supabase login
supabase link --project-ref <TU_PROJECT_REF>
supabase secrets set GEMINI_API_KEY="<TU_KEY>"
# Opcional si agregas Groq o NVIDIA NIM:
# supabase secrets set GROQ_API_KEY="<TU_KEY>" NVIDIA_API_KEY="<TU_KEY>"
supabase functions deploy evaluate-answer
supabase functions deploy pencil-to-latex
```

## 4. Sincronizar tu Mac con la nube
```bash
PYTHONPATH=/Users/vero/Documents/My_notes studio_worker/.venv/bin/python -m studio_worker.cli sync-supabase
```
*(Mientras no configures Supabase en la nube, puedes usar `serve-local` para conectar la app Flutter directo a tu Mac en red local).*
