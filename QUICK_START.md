# Quick Start Guide - OCR Worker Integration

Get your desktop OCR worker running with your Flutter app in 5 minutes!

## Prerequisites

- ✅ Flutter installed
- ✅ Python 3.8+ installed
- ✅ Local OCR server running on `http://localhost:8000/v1`
- ✅ Supabase account (already configured)

## Step 1: Setup Supabase (2 minutes)

### Create Database Table

Go to Supabase SQL Editor and run:

```sql
CREATE TABLE ocr_jobs (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    image_url TEXT NOT NULL,
    image_name TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    result TEXT,
    error TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    started_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_ocr_jobs_status ON ocr_jobs(status);
ALTER TABLE ocr_jobs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow all operations" ON ocr_jobs
    FOR ALL USING (true) WITH CHECK (true);
```

### Create Storage Bucket

1. Go to **Storage** in Supabase Dashboard
2. Click **New bucket**
3. Name: `ocr-images`
4. Make it **Public**
5. Click **Create**

## Step 2: Start Desktop Worker (1 minute)

```bash
cd ocr_worker
pip install -r requirements.txt
python worker.py
```

You should see:
```
🚀 Initialisation du worker OCR...
✅ Connexion établie avec Supabase et serveur OCR local
🤖 WORKER OCR DÉMARRÉ
⏳ En attente de jobs...
```

## Step 3: Run Flutter App (1 minute)

```bash
flutter pub get
flutter run
```

## Step 4: Test It! (1 minute)

1. **Open the app**
2. **Tap the cloud icon** in the app bar (to use Remote OCR)
3. **Tap the scan button**
4. **Scan a receipt**
5. **Watch the magic happen!** ✨

You'll see:
- Mobile: "Uploading image to cloud..."
- Worker: "🔄 Traitement du job..."
- Mobile: "Desktop worker processing..."
- Worker: "✅ Job terminé avec succès!"
- Mobile: Shows OCR results!

## Workflow

```
📱 Mobile App → 📤 Upload → ☁️ Supabase → 🖥️ Desktop Worker (RTX 5090) → ✅ Results → 📱 Mobile App
```

## Toggle Between OCR Modes

Tap the icon in the app bar:
- **☁️ Cloud icon** = Remote OCR (Desktop Worker with RTX 5090)
- **📱 Phone icon** = Local OCR (Google ML Kit)

## Troubleshooting

### Worker not processing jobs?
- Check worker is running: `python worker.py`
- Verify OCR server is running on `http://localhost:8000/v1`

### Mobile app can't upload?
- Check internet connection
- Verify `ocr-images` bucket exists in Supabase
- Check bucket is public

### Jobs stuck in "pending"?
- Restart the worker
- Check worker console for errors

## What's Next?

- Read `OCR_INTEGRATION_GUIDE.md` for detailed documentation
- Check `ocr_worker/README.md` for worker configuration
- Customize OCR prompts in `worker.py`
- Add authentication (optional)

## Support

Everything working? Great! 🎉

Having issues? Check:
1. Worker console logs
2. Mobile app logs
3. Supabase dashboard (Storage & Database)
4. `OCR_INTEGRATION_GUIDE.md` for detailed troubleshooting

---

**Pro Tip**: Keep the worker running in the background while using the app. It will automatically process all jobs!
