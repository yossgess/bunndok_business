# Architecture Diagram - OCR Worker System

## System Overview

```
╔════════════════════════════════════════════════════════════════════════╗
║                          MOBILE APP (Flutter)                           ║
╚════════════════════════════════════════════════════════════════════════╝
                                    │
                    ┌───────────────┴───────────────┐
                    │                               │
              [Local OCR]                    [Remote OCR]
                    │                               │
                    ▼                               ▼
        ┌─────────────────────┐       ┌─────────────────────────┐
        │  Google ML Kit      │       │  Supabase Cloud         │
        │  (On-Device)        │       │                         │
        │  • Fast (1-3s)      │       │  ┌──────────────────┐   │
        │  • Offline          │       │  │ Storage          │   │
        │  • Good accuracy    │       │  │ ocr-images/      │   │
        └─────────────────────┘       │  └──────────────────┘   │
                                      │                         │
                                      │  ┌──────────────────┐   │
                                      │  │ Database         │   │
                                      │  │ ocr_jobs table   │   │
                                      │  └──────────────────┘   │
                                      └─────────────────────────┘
                                                  │
                                                  │ Polling (5s)
                                                  ▼
                              ┌────────────────────────────────┐
                              │   DESKTOP WORKER (Python)      │
                              │                                │
                              │  ┌──────────────────────────┐  │
                              │  │ worker.py                │  │
                              │  │ • Poll for jobs          │  │
                              │  │ • Download images        │  │
                              │  │ • Process with OCR       │  │
                              │  │ • Update results         │  │
                              │  └──────────────────────────┘  │
                              │             │                  │
                              │             ▼                  │
                              │  ┌──────────────────────────┐  │
                              │  │ Local OCR Server         │  │
                              │  │ • RTX 5090 GPU           │  │
                              │  │ • dots.ocr model         │  │
                              │  │ • High accuracy          │  │
                              │  └──────────────────────────┘  │
                              └────────────────────────────────┘
```

## Data Flow - Remote OCR

```
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 1: User Scans Receipt                                          │
└─────────────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ┌──────────────────┐
                    │ Camera captures  │
                    │ receipt image    │
                    └──────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 2: Upload to Supabase Storage                                  │
└─────────────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ┌──────────────────────────┐
                    │ RemoteOcrService         │
                    │ .submitOcrJob()          │
                    │                          │
                    │ 1. Upload to Storage     │
                    │ 2. Get public URL        │
                    │ 3. Create job in DB      │
                    └──────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 3: Job Created in Database                                     │
└─────────────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────┴─────────┐
                    │ ocr_jobs table    │
                    │ ─────────────────  │
                    │ id: uuid          │
                    │ image_url: url    │
                    │ status: pending   │
                    │ result: null      │
                    └───────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 4: Worker Detects Job (Polling)                                │
└─────────────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────┴──────────┐
                    │ worker.py          │
                    │ Every 5 seconds:   │
                    │ SELECT * FROM      │
                    │ ocr_jobs WHERE     │
                    │ status='pending'   │
                    └────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 5: Worker Processes Job                                        │
└─────────────────────────────────────────────────────────────────────┘
                              │
            ┌─────────────────┼─────────────────┐
            ▼                 ▼                 ▼
    ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
    │ Update       │  │ Download     │  │ Process      │
    │ status to    │  │ image from   │  │ with OCR     │
    │ 'processing' │  │ Storage      │  │ server       │
    └──────────────┘  └──────────────┘  └──────────────┘
                              │
                              ▼
                    ┌──────────────────┐
                    │ OCR Result       │
                    │ (extracted text) │
                    └──────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 6: Worker Updates Database                                     │
└─────────────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────┴─────────┐
                    │ UPDATE ocr_jobs   │
                    │ SET               │
                    │ status='completed'│
                    │ result='...'      │
                    │ completed_at=NOW()│
                    └───────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 7: Mobile App Polls and Gets Result                            │
└─────────────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────┴──────────┐
                    │ RemoteOcrService   │
                    │ .waitForCompletion()│
                    │                    │
                    │ Poll every 2s      │
                    │ until completed    │
                    └────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│ STEP 8: Display Results to User                                     │
└─────────────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────┴──────────┐
                    │ ScanScreen         │
                    │ • Raw OCR text     │
                    │ • Parsed data      │
                    │ • Merchant name    │
                    │ • Total amount     │
                    │ • Date             │
                    └────────────────────┘
```

## Component Interaction

```
┌────────────────────────────────────────────────────────────────────┐
│                         FLUTTER APP                                 │
│                                                                     │
│  ┌──────────────────┐         ┌──────────────────────────────┐    │
│  │  ScanScreen      │────────▶│  RemoteOcrService            │    │
│  │                  │         │                              │    │
│  │  • UI            │         │  • submitOcrJob()            │    │
│  │  • User actions  │         │  • waitForJobCompletion()    │    │
│  │  • Display       │         │  • getJobStatus()            │    │
│  └──────────────────┘         └──────────────────────────────┘    │
│                                            │                       │
│                                            ▼                       │
│                               ┌──────────────────────────────┐    │
│                               │  SupabaseService             │    │
│                               │                              │    │
│                               │  • client.storage            │    │
│                               │  • client.from('ocr_jobs')   │    │
│                               └──────────────────────────────┘    │
└────────────────────────────────────────────────────────────────────┘
                                            │
                                            │ HTTPS
                                            ▼
┌────────────────────────────────────────────────────────────────────┐
│                         SUPABASE CLOUD                              │
│                                                                     │
│  ┌──────────────────┐         ┌──────────────────────────────┐    │
│  │  Storage         │         │  PostgreSQL Database         │    │
│  │  ocr-images/     │         │                              │    │
│  │                  │         │  ocr_jobs table:             │    │
│  │  • Images        │         │  ┌────────────────────────┐  │    │
│  │  • Public URLs   │         │  │ id (uuid)              │  │    │
│  └──────────────────┘         │  │ image_url (text)       │  │    │
│                               │  │ status (text)          │  │    │
│                               │  │ result (text)          │  │    │
│                               │  │ error (text)           │  │    │
│                               │  │ created_at (timestamp) │  │    │
│                               │  │ started_at (timestamp) │  │    │
│                               │  │ completed_at (timestamp)│ │    │
│                               │  └────────────────────────┘  │    │
│                               └──────────────────────────────┘    │
└────────────────────────────────────────────────────────────────────┘
                                            │
                                            │ Polling (5s)
                                            ▼
┌────────────────────────────────────────────────────────────────────┐
│                      DESKTOP WORKER                                 │
│                                                                     │
│  ┌──────────────────────────────────────────────────────────────┐ │
│  │  worker.py                                                    │ │
│  │                                                               │ │
│  │  while True:                                                  │ │
│  │      jobs = fetch_pending_jobs()                              │ │
│  │      for job in jobs:                                         │ │
│  │          update_status('processing')                          │ │
│  │          image = download_image(job.image_url)                │ │
│  │          result = process_ocr(image)                          │ │
│  │          update_status('completed', result)                   │ │
│  │      sleep(5)                                                 │ │
│  └──────────────────────────────────────────────────────────────┘ │
│                                  │                                 │
│                                  ▼                                 │
│  ┌──────────────────────────────────────────────────────────────┐ │
│  │  Local OCR Server (http://localhost:8000/v1)                 │ │
│  │                                                               │ │
│  │  • Model: rednote-hilab/dots.ocr                             │ │
│  │  • GPU: RTX 5090                                             │ │
│  │  • Input: Base64 encoded image                               │ │
│  │  • Output: Extracted text                                    │ │
│  └──────────────────────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────────────┘
```

## State Transitions

```
                    ┌──────────────┐
                    │   PENDING    │
                    │              │
                    │ Job created  │
                    │ by mobile    │
                    └──────┬───────┘
                           │
                           │ Worker picks up job
                           ▼
                    ┌──────────────┐
                    │  PROCESSING  │
                    │              │
                    │ Worker is    │
                    │ processing   │
                    └──────┬───────┘
                           │
                ┌──────────┴──────────┐
                │                     │
         Success│                     │Error
                ▼                     ▼
        ┌──────────────┐      ┌──────────────┐
        │  COMPLETED   │      │    FAILED    │
        │              │      │              │
        │ Result saved │      │ Error saved  │
        └──────────────┘      └──────────────┘
```

## Sequence Diagram

```
Mobile App          Supabase           Desktop Worker      OCR Server
    │                   │                     │                 │
    │ 1. Upload image   │                     │                 │
    ├──────────────────▶│                     │                 │
    │                   │                     │                 │
    │ 2. Create job     │                     │                 │
    ├──────────────────▶│                     │                 │
    │                   │                     │                 │
    │                   │ 3. Poll for jobs    │                 │
    │                   │◀────────────────────┤                 │
    │                   │                     │                 │
    │                   │ 4. Return pending   │                 │
    │                   ├────────────────────▶│                 │
    │                   │                     │                 │
    │                   │ 5. Update status    │                 │
    │                   │◀────────────────────┤                 │
    │                   │                     │                 │
    │                   │ 6. Download image   │                 │
    │                   ├────────────────────▶│                 │
    │                   │                     │                 │
    │                   │                     │ 7. Process OCR  │
    │                   │                     ├────────────────▶│
    │                   │                     │                 │
    │                   │                     │ 8. Return text  │
    │                   │                     │◀────────────────┤
    │                   │                     │                 │
    │                   │ 9. Update result    │                 │
    │                   │◀────────────────────┤                 │
    │                   │                     │                 │
    │ 10. Poll status   │                     │                 │
    ├──────────────────▶│                     │                 │
    │                   │                     │                 │
    │ 11. Return result │                     │                 │
    │◀──────────────────┤                     │                 │
    │                   │                     │                 │
    │ 12. Display       │                     │                 │
    │                   │                     │                 │
```

## File Structure

```
bundok-business/
│
├── lib/
│   ├── models/
│   │   ├── document_model.dart
│   │   └── ocr_job_model.dart          ← NEW
│   │
│   ├── services/
│   │   ├── ocr_service.dart            (Local OCR)
│   │   ├── remote_ocr_service.dart     ← NEW
│   │   ├── supabase_service.dart       (Updated)
│   │   └── storage_service.dart
│   │
│   ├── screens/
│   │   └── scan_screen.dart            (Updated)
│   │
│   └── main.dart                       (Updated)
│
├── ocr_worker/                         ← NEW DIRECTORY
│   ├── config.py
│   ├── worker.py
│   ├── submit_job.py
│   ├── get_result.py
│   ├── upload_and_submit.py
│   ├── requirements.txt
│   ├── README.md
│   └── .gitignore
│
├── OCR_INTEGRATION_GUIDE.md            ← NEW
├── QUICK_START.md                      ← NEW
├── INTEGRATION_SUMMARY.md              ← NEW
└── ARCHITECTURE_DIAGRAM.md             ← NEW (this file)
```

## Technology Stack

```
┌─────────────────────────────────────────────────────────────┐
│                      MOBILE APP                              │
│                                                              │
│  • Flutter 3.0+                                             │
│  • Dart                                                     │
│  • supabase_flutter: ^2.3.4                                │
│  • google_mlkit_text_recognition: ^0.11.0                  │
│  • image_picker: ^1.0.7                                    │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                      BACKEND                                 │
│                                                              │
│  • Supabase (PostgreSQL + Storage)                         │
│  • Row Level Security (RLS)                                │
│  • Public Storage Bucket                                   │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                   DESKTOP WORKER                             │
│                                                              │
│  • Python 3.8+                                              │
│  • supabase-py: ^2.3.4                                     │
│  • openai: ^1.12.0                                         │
│  • requests: ^2.31.0                                       │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                      OCR ENGINE                              │
│                                                              │
│  • Local OCR Server                                         │
│  • Model: rednote-hilab/dots.ocr                           │
│  • GPU: NVIDIA RTX 5090                                    │
│  • API: OpenAI-compatible                                  │
└─────────────────────────────────────────────────────────────┘
```

This architecture provides a scalable, reliable, and user-friendly OCR processing system!
