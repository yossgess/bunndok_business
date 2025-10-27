# OCR Worker Integration Guide

This guide explains how the desktop OCR worker is integrated with your Flutter mobile app.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     MOBILE APP (Flutter)                     │
│  ┌────────────────────────────────────────────────────────┐ │
│  │  1. User scans receipt with camera                     │ │
│  │  2. Image saved locally                                │ │
│  │  3. Choose OCR mode (Local or Remote)                  │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
        ┌───────────────────────────────────────┐
        │  Remote OCR?                          │
        └───────────────────────────────────────┘
                │                    │
         YES    │                    │  NO
                │                    │
                ▼                    ▼
    ┌──────────────────┐    ┌──────────────────┐
    │ Upload to        │    │ Process with     │
    │ Supabase Storage │    │ Google ML Kit    │
    │ + Create Job     │    │ (On-device)      │
    └──────────────────┘    └──────────────────┘
                │                    │
                ▼                    │
    ┌──────────────────┐            │
    │ Supabase         │            │
    │ ocr_jobs table   │            │
    │ status: pending  │            │
    └──────────────────┘            │
                │                    │
                ▼                    │
    ┌──────────────────────────┐    │
    │ DESKTOP WORKER           │    │
    │ (Polling every 5s)       │    │
    │                          │    │
    │ 1. Fetch pending jobs    │    │
    │ 2. Download image        │    │
    │ 3. Process with RTX 5090 │    │
    │ 4. Save result to DB     │    │
    └──────────────────────────┘    │
                │                    │
                ▼                    │
    ┌──────────────────┐            │
    │ Mobile polls DB  │            │
    │ for completion   │            │
    └──────────────────┘            │
                │                    │
                └────────┬───────────┘
                         ▼
              ┌──────────────────────┐
              │ Display OCR Results  │
              │ + Parsed Data        │
              └──────────────────────┘
```

## Components

### 1. Flutter App Components

#### Models
- **`ocr_job_model.dart`**: Represents OCR jobs with status tracking
  - Status: `pending`, `processing`, `completed`, `failed`

#### Services
- **`remote_ocr_service.dart`**: Handles remote OCR workflow
  - Upload images to Supabase Storage
  - Create OCR jobs in database
  - Poll for job completion
  - Retrieve results

- **`supabase_service.dart`**: Supabase client initialization
  - Pre-configured with your Supabase credentials
  - Manages connection to cloud backend

#### UI
- **`scan_screen.dart`**: Main scanning interface
  - Toggle between Local and Remote OCR
  - Real-time status updates
  - Progress indicators
  - Results display

### 2. Desktop Worker Components

Located in `ocr_worker/` directory:

- **`worker.py`**: Main worker process
  - Polls Supabase for pending jobs
  - Downloads images
  - Processes with local OCR server
  - Updates job status

- **`config.py`**: Configuration
  - Supabase credentials
  - OCR server settings
  - Polling interval

- **`submit_job.py`**: Manual job submission (testing)
- **`get_result.py`**: Check job status (testing)
- **`upload_and_submit.py`**: Upload local images (testing)

## Setup Instructions

### Step 1: Setup Supabase

1. **Create the `ocr_jobs` table**:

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
CREATE INDEX idx_ocr_jobs_created_at ON ocr_jobs(created_at);

ALTER TABLE ocr_jobs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow all operations" ON ocr_jobs
    FOR ALL
    USING (true)
    WITH CHECK (true);
```

2. **Create the `ocr-images` storage bucket**:
   - Go to Supabase Dashboard → Storage
   - Create new bucket: `ocr-images`
   - Make it public (or configure appropriate policies)

### Step 2: Setup Desktop Worker

1. **Install Python dependencies**:
```bash
cd ocr_worker
pip install -r requirements.txt
```

2. **Start your local OCR server** (with RTX 5090):
   - Ensure it's running on `http://localhost:8000/v1`
   - Using model: `rednote-hilab/dots.ocr`

3. **Start the worker**:
```bash
python worker.py
```

You should see:
```
🚀 Initialisation du worker OCR...
✅ Connexion établie avec Supabase et serveur OCR local
🤖 WORKER OCR DÉMARRÉ
⏳ En attente de jobs...
```

### Step 3: Run the Flutter App

1. **Install dependencies**:
```bash
flutter pub get
```

2. **Run the app**:
```bash
flutter run
```

3. **The app will**:
   - Initialize Supabase on startup
   - Connect to your cloud backend
   - Be ready to scan receipts

## Usage

### Scanning a Receipt

1. **Open the app** and tap the scan button
2. **Choose OCR mode** (tap cloud/phone icon in app bar):
   - 🖥️ **Remote OCR**: Uses desktop worker with RTX 5090
   - 📱 **Local OCR**: Uses Google ML Kit on device

3. **Scan the receipt** using the camera
4. **Wait for processing**:
   - Remote: "Uploading → Waiting for worker → Processing → Done"
   - Local: "Processing → Done"

5. **View results**:
   - Raw OCR text
   - Parsed data (merchant, amount, date)
   - OCR metadata

### Workflow Details

#### Remote OCR Flow (Desktop Worker)

1. **Mobile App**:
   ```dart
   // Upload image to Supabase Storage
   final jobId = await remoteOcrService.submitOcrJob(imagePath);
   
   // Wait for completion with status updates
   final result = await remoteOcrService.waitForJobCompletion(
     jobId,
     onStatusUpdate: (job) {
       // Update UI with job status
     },
   );
   ```

2. **Desktop Worker**:
   ```python
   # Poll for pending jobs
   jobs = supabase.table('ocr_jobs').select('*').eq('status', 'pending').execute()
   
   # Process each job
   for job in jobs:
       # Download image
       image_data = download_image(job['image_url'])
       
       # Process with OCR
       result = process_ocr(image_data)
       
       # Save result
       supabase.table('ocr_jobs').update({
           'status': 'completed',
           'result': result
       }).eq('id', job_id).execute()
   ```

3. **Mobile App**:
   ```dart
   // Receives result and displays to user
   ```

#### Local OCR Flow

1. **Mobile App**:
   ```dart
   // Process directly with Google ML Kit
   final document = await ocrService.processDocument(imagePath);
   
   // Display results immediately
   ```

## Configuration

### Mobile App Configuration

In `lib/services/supabase_service.dart`:
```dart
static const String _supabaseUrl = 'https://ngrmtwhlzehyjqcdspqh.supabase.co';
static const String _supabaseAnonKey = 'your-anon-key';
```

### Worker Configuration

In `ocr_worker/config.py`:
```python
SUPABASE_URL = "https://ngrmtwhlzehyjqcdspqh.supabase.co"
SUPABASE_KEY = "your-anon-key"
OCR_API_URL = "http://localhost:8000/v1"
OCR_MODEL = "rednote-hilab/dots.ocr"
POLLING_INTERVAL = 5  # seconds
```

## Testing

### Test Remote OCR

1. **Start the worker**:
```bash
cd ocr_worker
python worker.py
```

2. **Upload a test image**:
```bash
python upload_and_submit.py path/to/receipt.jpg
```

3. **Watch the worker process it**:
```
📋 1 job(s) en attente
🔄 Traitement du job abc12345...
   📥 Téléchargement de l'image...
   🔍 Analyse OCR en cours...
   ✅ Job abc12345 terminé avec succès!
```

4. **Check the result**:
```bash
python get_result.py <job_id>
```

### Test Mobile App

1. **Run the app**
2. **Toggle to Remote OCR** (cloud icon)
3. **Scan a receipt**
4. **Watch the progress**:
   - "Uploading image to cloud..."
   - "Waiting for desktop worker..."
   - "Desktop worker processing..."
   - "Parsing results..."
   - "Completed!"

## Performance Comparison

| Feature | Local OCR (ML Kit) | Remote OCR (RTX 5090) |
|---------|-------------------|----------------------|
| **Speed** | 1-3 seconds | 5-10 seconds (includes upload) |
| **Accuracy** | Good | Excellent |
| **Offline** | ✅ Yes | ❌ No |
| **Complex receipts** | Fair | Excellent |
| **Battery usage** | Higher | Lower |
| **Network required** | No | Yes |

## Troubleshooting

### Mobile App Issues

**Problem**: "Supabase not initialized"
- **Solution**: Check that `SupabaseService.initialize()` is called in `main()`

**Problem**: Images not uploading
- **Solution**: 
  - Verify internet connection
  - Check Supabase credentials
  - Ensure `ocr-images` bucket exists and is accessible

**Problem**: Jobs stuck in "pending"
- **Solution**: Check that desktop worker is running

### Worker Issues

**Problem**: Worker not finding jobs
- **Solution**:
  - Verify Supabase credentials in `config.py`
  - Check table name is `ocr_jobs`
  - Ensure RLS policies allow access

**Problem**: OCR processing fails
- **Solution**:
  - Check local OCR server is running
  - Verify `OCR_API_URL` is correct
  - Test OCR server independently

**Problem**: Can't download images
- **Solution**:
  - Check image URLs are publicly accessible
  - Verify storage bucket permissions
  - Test URL in browser

## Advanced Features

### Custom OCR Prompts

Modify the OCR prompt in `worker.py`:
```python
result = process_ocr(
    image_data, 
    prompt="Extract all text from this receipt, including merchant name, items, prices, and total."
)
```

### Retry Failed Jobs

Add retry logic in `worker.py`:
```python
if job['retry_count'] < MAX_RETRIES:
    # Retry the job
    supabase.table('ocr_jobs').update({
        'status': 'pending',
        'retry_count': job['retry_count'] + 1
    }).eq('id', job_id).execute()
```

### Batch Processing

Process multiple images at once:
```python
# In worker.py
for job in jobs[:5]:  # Process 5 at a time
    # Process in parallel using threading
```

## Security Best Practices

1. **Use environment variables** for sensitive credentials
2. **Implement proper RLS policies** in Supabase
3. **Validate image uploads** (size, type, content)
4. **Rate limit** job submissions
5. **Monitor worker logs** for suspicious activity
6. **Use HTTPS** for all network requests

## Next Steps

- [ ] Add authentication to mobile app
- [ ] Implement user-specific job queues
- [ ] Add job priority levels
- [ ] Create admin dashboard for monitoring
- [ ] Add webhook notifications for job completion
- [ ] Implement job expiration/cleanup
- [ ] Add support for multiple OCR models
- [ ] Create batch upload feature

## Support

For issues or questions:
1. Check the logs (worker and mobile app)
2. Verify all services are running
3. Test each component independently
4. Review this guide for configuration errors
