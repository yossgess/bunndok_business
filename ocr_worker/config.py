# Configuration Supabase et OCR
SUPABASE_URL = "https://ngrmtwhlzehyjqcdspqh.supabase.co"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5ncm10d2hsemVoeWpxY2RzcHFoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE1ODUzNTgsImV4cCI6MjA3NzE2MTM1OH0.sHvp7MmSZtsFa1FzAu_0nZLvzB1zWsVRDbSZevUQ_Yk"

# Configuration serveur OCR local
OCR_API_URL = "http://localhost:8000/v1"
OCR_MODEL = "rednote-hilab/dots.ocr"

# Configuration du worker
POLLING_INTERVAL = 5  # Vérifier toutes les 5 secondes
MAX_RETRIES = 3  # Nombre de tentatives en cas d'erreur
