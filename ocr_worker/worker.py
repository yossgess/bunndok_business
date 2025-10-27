import time
import base64
import requests
from datetime import datetime
from supabase import create_client
from openai import OpenAI
from config import *

# Initialisation
print("🚀 Initialisation du worker OCR...")
supabase = create_client(SUPABASE_URL, SUPABASE_KEY)
ocr_client = OpenAI(api_key="EMPTY", base_url=OCR_API_URL)
print("✅ Connexion établie avec Supabase et serveur OCR local")

def download_image(url):
    """Télécharge une image depuis une URL"""
    response = requests.get(url)
    response.raise_for_status()
    return response.content

def process_ocr(image_data, prompt="Extract all text from this image."):
    """Traite une image avec le modèle OCR"""
    # Encoder en base64
    image_b64 = base64.b64encode(image_data).decode('utf-8')
    
    # Préparer le message
    messages = [{
        "role": "user",
        "content": [
            {
                "type": "image_url",
                "image_url": {"url": f"data:image/jpeg;base64,{image_b64}"}
            },
            {"type": "text", "text": prompt}
        ]
    }]
    
    # Envoyer la requête
    response = ocr_client.chat.completions.create(
        model=OCR_MODEL,
        messages=messages,
        max_tokens=4096,
        temperature=0.1
    )
    
    return response.choices[0].message.content

def process_pending_jobs():
    """Traite tous les jobs en attente"""
    try:
        # Récupérer les jobs pending
        response = supabase.table('ocr_jobs')\
            .select('*')\
            .eq('status', 'pending')\
            .order('created_at')\
            .execute()
        
        jobs = response.data
        
        if not jobs:
            return 0
        
        print(f"\n📋 {len(jobs)} job(s) en attente")
        
        for job in jobs:
            job_id = job['id']
            print(f"\n🔄 Traitement du job {job_id[:8]}...")
            print(f"   Image: {job.get('image_name', 'N/A')}")
            
            try:
                # Marquer comme "processing"
                supabase.table('ocr_jobs').update({
                    'status': 'processing',
                    'started_at': datetime.utcnow().isoformat()
                }).eq('id', job_id).execute()
                
                # Télécharger l'image
                print("   📥 Téléchargement de l'image...")
                image_data = download_image(job['image_url'])
                
                # Traiter avec OCR
                print("   🔍 Analyse OCR en cours...")
                result = process_ocr(image_data)
                
                # Sauvegarder le résultat
                supabase.table('ocr_jobs').update({
                    'status': 'completed',
                    'result': result,
                    'completed_at': datetime.utcnow().isoformat()
                }).eq('id', job_id).execute()
                
                print(f"   ✅ Job {job_id[:8]} terminé avec succès!")
                print(f"   📄 Résultat: {result[:100]}..." if len(result) > 100 else f"   📄 Résultat: {result}")
                
            except Exception as e:
                error_msg = str(e)
                print(f"   ❌ Erreur: {error_msg}")
                
                # Marquer comme failed
                supabase.table('ocr_jobs').update({
                    'status': 'failed',
                    'error': error_msg,
                    'completed_at': datetime.utcnow().isoformat()
                }).eq('id', job_id).execute()
        
        return len(jobs)
        
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des jobs: {e}")
        return 0

def main():
    """Boucle principale du worker"""
    print(f"\n{'='*60}")
    print("🤖 WORKER OCR DÉMARRÉ")
    print(f"{'='*60}")
    print(f"📡 Serveur OCR: {OCR_API_URL}")
    print(f"🗄️  Supabase: {SUPABASE_URL}")
    print(f"⏱️  Intervalle de polling: {POLLING_INTERVAL}s")
    print(f"{'='*60}\n")
    
    print("⏳ En attente de jobs... (Ctrl+C pour arrêter)\n")
    
    try:
        while True:
            processed = process_pending_jobs()
            
            if processed == 0:
                print(".", end="", flush=True)  # Point pour montrer que ça tourne
            
            time.sleep(POLLING_INTERVAL)
            
    except KeyboardInterrupt:
        print("\n\n🛑 Arrêt du worker...")
        print("👋 Au revoir!\n")

if __name__ == "__main__":
    main()
