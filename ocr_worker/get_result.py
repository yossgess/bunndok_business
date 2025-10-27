import argparse
import time
from supabase import create_client
from config import *

supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

def get_job_result(job_id, wait=False):
    """Récupère le résultat d'un job"""
    
    print(f"🔍 Recherche du job {job_id}...")
    
    if wait:
        print("⏳ Attente du résultat (Ctrl+C pour arrêter)...")
        
    while True:
        response = supabase.table('ocr_jobs')\
            .select('*')\
            .eq('id', job_id)\
            .execute()
        
        if not response.data:
            print("❌ Job introuvable!")
            return
        
        job = response.data[0]
        status = job['status']
        
        print(f"\n📊 Status: {status}")
        
        if status == 'completed':
            print(f"\n✅ JOB TERMINÉ!")
            print(f"{'='*60}")
            print(f"📄 Résultat OCR:")
            print(f"{'='*60}")
            print(job['result'])
            print(f"{'='*60}\n")
            break
            
        elif status == 'failed':
            print(f"\n❌ JOB ÉCHOUÉ!")
            print(f"Erreur: {job.get('error', 'Unknown error')}")
            break
            
        elif status == 'processing':
            print("🔄 En cours de traitement...")
            
        elif status == 'pending':
            print("⏳ En attente de traitement...")
        
        if not wait:
            break
            
        time.sleep(2)
        print(".", end="", flush=True)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description='Récupérer le résultat d\'un job OCR')
    parser.add_argument('job_id', help='ID du job')
    parser.add_argument('--wait', action='store_true', help='Attendre le résultat')
    
    args = parser.parse_args()
    
    get_job_result(args.job_id, args.wait)
