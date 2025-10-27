import argparse
from pathlib import Path
from datetime import datetime
from supabase import create_client
from config import *

supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

def upload_and_submit(image_path):
    """Upload une image vers Supabase Storage et crée un job OCR"""
    
    image_path = Path(image_path)
    
    if not image_path.exists():
        print(f"❌ Erreur: Le fichier '{image_path}' n'existe pas!")
        return
    
    print(f"📸 Image locale: {image_path.name}")
    print(f"   Taille: {image_path.stat().st_size / 1024:.1f} KB")
    
    # Générer un nom unique pour l'image
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    storage_path = f"{timestamp}_{image_path.name}"
    
    # Lire le fichier
    with open(image_path, 'rb') as f:
        file_data = f.read()
    
    # Upload vers Supabase Storage
    print(f"\n📤 Upload vers Supabase Storage...")
    try:
        supabase.storage.from_('ocr-images').upload(
            storage_path,
            file_data,
            file_options={"content-type": "image/jpeg"}
        )
        print(f"✅ Image uploadée: {storage_path}")
    except Exception as e:
        print(f"❌ Erreur upload: {e}")
        return
    
    # Obtenir l'URL publique
    image_url = supabase.storage.from_('ocr-images').get_public_url(storage_path)
    print(f"🔗 URL publique: {image_url}")
    
    # Créer le job OCR
    print(f"\n📋 Création du job OCR...")
    response = supabase.table('ocr_jobs').insert({
        'image_url': image_url,
        'image_name': image_path.name,
        'status': 'pending'
    }).execute()
    
    job = response.data[0]
    job_id = job['id']
    
    print(f"\n✅ Job créé avec succès!")
    print(f"   Job ID: {job_id}")
    print(f"\n💡 Le worker va traiter cette image automatiquement!")
    print(f"   Pour voir le résultat en temps réel:")
    print(f"   python get_result.py {job_id} --wait")
    
    return job_id

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description='Upload une image vers Supabase et créer un job OCR')
    parser.add_argument('image_path', help='Chemin vers l\'image locale')
    
    args = parser.parse_args()
    
    upload_and_submit(args.image_path)
