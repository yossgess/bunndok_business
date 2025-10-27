# OCR Worker - Desktop Processing

This directory contains the Python worker scripts that run on your desktop computer (with RTX 5090) to process OCR jobs from the mobile app.

## Workflow

```
Mobile App (Flutter)
    ↓ (upload image)
Supabase Storage + Database
    ↓ (polling every 5s)
Desktop Worker (RTX 5090)
    ↓ (OCR processing)
Supabase Database (results)
    ↓
Mobile App (display results)
```

## Setup

### 1. Install Python Dependencies

```bash
cd ocr_worker
pip install -r requirements.txt
```

### 2. Setup Local OCR Server

Make sure you have your local OCR server running on `http://localhost:8000/v1` with the `rednote-hilab/dots.ocr` model.

### 3. Configure Supabase

The configuration is already set in `config.py`. The worker connects to:
- **Supabase URL**: `https://ngrmtwhlzehyjqcdspqh.supabase.co`
- **Storage Bucket**: `ocr-images`
- **Database Table**: `ocr_jobs`

### 4. Create Supabase Table

Run this SQL in your Supabase SQL Editor:

```sql
-- Create ocr_jobs table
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

-- Create index for faster queries
CREATE INDEX idx_ocr_jobs_status ON ocr_jobs(status);
CREATE INDEX idx_ocr_jobs_created_at ON ocr_jobs(created_at);

-- Enable Row Level Security (optional)
ALTER TABLE ocr_jobs ENABLE ROW LEVEL SECURITY;

-- Create policy to allow all operations (adjust based on your auth setup)
CREATE POLICY "Allow all operations" ON ocr_jobs
    FOR ALL
    USING (true)
    WITH CHECK (true);
```

### 5. Create Storage Bucket

In Supabase Dashboard:
1. Go to **Storage**
2. Create a new bucket named `ocr-images`
3. Make it **public** (or configure appropriate policies)

## Usage

### Start the Worker

```bash
python worker.py
```

The worker will:
- Poll Supabase every 5 seconds for pending jobs
- Download images from Supabase Storage
- Process them with your local OCR server
- Save results back to Supabase

### Manual Job Submission (Testing)

Submit a job with an image URL:
```bash
python submit_job.py "https://example.com/receipt.jpg"
```

Upload a local image and submit:
```bash
python upload_and_submit.py "path/to/receipt.jpg"
```

Check job result:
```bash
python get_result.py <job_id>
```

Wait for job completion:
```bash
python get_result.py <job_id> --wait
```

## Configuration

Edit `config.py` to customize:

- `POLLING_INTERVAL`: How often to check for new jobs (default: 5 seconds)
- `MAX_RETRIES`: Number of retry attempts for failed jobs (default: 3)
- `OCR_API_URL`: Your local OCR server URL
- `OCR_MODEL`: OCR model to use

## Mobile App Integration

The mobile app automatically:
1. Scans a receipt using the camera
2. Uploads the image to Supabase Storage
3. Creates a job in the `ocr_jobs` table
4. Polls for job completion
5. Displays the OCR results

You can toggle between:
- **Remote OCR** (Desktop Worker with RTX 5090) - High accuracy
- **Local OCR** (Google ML Kit on device) - Faster, works offline

## Troubleshooting

### Worker not picking up jobs
- Check that the worker is running
- Verify Supabase credentials in `config.py`
- Check network connectivity

### OCR processing fails
- Ensure your local OCR server is running
- Check `OCR_API_URL` and `OCR_MODEL` in `config.py`
- Verify the image URL is accessible

### Images not uploading from mobile
- Check Supabase Storage bucket exists and is public
- Verify mobile app has internet connection
- Check Supabase credentials in Flutter app

## Performance

With RTX 5090:
- Average processing time: 2-5 seconds per receipt
- Supports high-resolution images
- Advanced OCR model for better accuracy

## Security Notes

⚠️ **Important**: The Supabase keys in this repository are for development. For production:
1. Use environment variables for sensitive credentials
2. Implement proper Row Level Security (RLS) policies
3. Use service role keys only on the server side
4. Restrict storage bucket access appropriately
