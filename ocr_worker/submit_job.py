import argparse
from supabase import create_client
from config import *

# Initialisation
supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

def submit_ocr_job(image_url, image_name=None):
    """Soumet un job OCR à la file d'attente"""
    
    if image_name is None:
        image_name = image_url.split('/')[-1]
    
    print(f"📤 Soumission du job OCR...")
    print(f"   Image: {image_name}")
    print(f"   URL: {image_url}")
    
    # Créer le job
    response = supabase.table('ocr_jobs').insert({
        'image_url': image_url,
        'image_name': image_name,
        'status': 'pending'
    }).execute()
    
    job = response.data[0]
    job_id = job['id']
    
    print(f"\n✅ Job créé avec succès!")
    print(f"   Job ID: {job_id}")
    print(f"\n💡 Pour voir le résultat, utilisez:")
    print(f"   python get_result.py {job_id}")
    
    return job_id

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description='Soumettre un job OCR')
    parser.add_argument('image_url', help='URL de l\'image à traiter')
    parser.add_argument('--name', help='Nom de l\'image (optionnel)')
    
    args = parser.parse_args()
    
    submit_ocr_job(args.image_url, args.name)
