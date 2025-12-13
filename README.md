# Generate Voice API (Rails)

A Ruby on Rails API that converts text into speech using **ElevenLabs**, supports **async processing with Sidekiq**, includes a **fallback TTS mechanism**, stores audio using **ActiveStorage (Cloudinary / free alternative)**, and exposes a simple **UI for testing**.

---

## Tech Stack

- **Ruby**: 3.2.2  
- **Rails**: ~> 8.0.4  
- **Database**: PostgreSQL (or SQLite for local dev)  
- **Background Jobs**: Sidekiq  
- **Queue Store**: Redis  
- **File Storage**: ActiveStorage (Cloudinary)  
- **TTS Provider**: ElevenLabs (Primary) + Fallback TTS  
- **HTTP Client**: Faraday  

---

## Features

- `/generate_voice` API endpoint
- Async & sync voice generation
- ElevenLabs TTS integration
- Automatic fallback if ElevenLabs fails
- Background job processing via Sidekiq
- Audio file storage and public URL generation
- Status tracking (`queued`, `processing`, `done`, `failed`)
- Simple demo UI for testing

---

## API Endpoints

### 1️⃣ Generate Voice
**POST** `/generate_voice`

```json
{
  "text": "Hello from Rails",
  "async": true
}
```
Async Response
```

{
  "id": 1,
  "status": "queued",
  "status_url": "/voice_generations/1"
}
```
Sync Response
```
{
  "id": 1,
  "provider": "elevenlabs",
  "url": "https://storage-url/audio.mp3"
}
```

### 2️⃣ Check Status

**POST** `GET /voice_generations/:id
```
{
  "id": 1,
  "status": "done",
  "provider": "fallback",
  "url": "https://storage-url/audio.wav"
}
```

### Data Model
VoiceGeneration
```
id: integer
text: text
status: enum [queued, processing, done, failed]
provider: string
error: text
created_at: datetime
updated_at: datetime
```

- Uses has_one_attached :audio

- Tracks lifecycle of voice generation


### Background Job Flow

1. API creates VoiceGeneration record (queued)

2. GenerateVoiceJob is enqueued

3. Job updates status → processing

4. Calls GenerateVoiceService

5. Service:

  - Tries ElevenLabs

  - Falls back if it fails

6. Audio attached via ActiveStorage

7. Status updated to `done` or `failed`


### Fallback Mechanism (Important)

If ElevenLabs:

- returns an error

- times out

- has invalid credentials

➡️ The system automatically generates a fallback audio file
➡️ Ensures the request never fails completely
➡️ Provider is stored as `fallback`

This improves reliability and fault tolerance.


### Storage

- Uses ActiveStorage

- Configured with Cloudinary (free alternative to S3)

- Public URL returned via Rails blob redirect


### Demo UI

- Accessible at:
```
/generate_voice
```

- Allows:

  - Entering text

  - Choosing async mode

  - Polling status

  - Playing generated audio


### Setup Instructions
### 1️⃣ Clone Repository

```
git clone https://github.com/Kohad/TheGenerate_Voice.git
cd directory
```

### 2️⃣ Install Dependencies
```
bundle install
```

### 3️⃣ Install Redis (Required)
macOS
```
brew install redis
brew services start redis
```
Ubuntu / Linux
```
sudo apt update
sudo apt install redis-server
redis-server
```

Verify:
```
redis-cli ping
# => PONG
```

### 4️⃣ Environment Variables

Create .env from example:
```
cp .env.example .env
```

Fill values:
```
env

ELEVENLABS_API_KEY=your_api_key
ELEVENLABS_DEFAULT_VOICE_ID=your_voice_id

CLOUDINARY_CLOUD_NAME=your_cloud_name
CLOUDINARY_API_KEY=your_key
CLOUDINARY_API_SECRET=your_secret

REDIS_URL=redis://localhost:6379/1
```

⚠️ Do NOT commit .env

### 5️⃣ Database Setup
```
rails db:create
rails db:migrate
```

### 6️⃣ Start Services
Terminal 1 – Rails
```
rails s
```
Terminal 2 – Sidekiq
```
bundle exec sidekiq
```

### 7️⃣ Access Sidekiq UI
```
http://localhost:3000/sidekiq
```

### Sidekiq Status Explanation

- Queued → Job waiting

- Busy → Job running

- Processed → Completed successfully

- Failed → Error occurred

Your app updates DB status independently:

- queued

- processing

- done

- failed

