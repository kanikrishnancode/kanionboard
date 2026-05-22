# 🚀 HR Onboarding App — Deployment Guide

Three ways to host. Pick one.

---

## Option A — Free Cloud (Netlify + Railway + MongoDB Atlas)
**Best for:** Quick launch, no server to manage, $0/month

---

### Step 1: MongoDB Atlas (Database)

1. Go to https://mongodb.com/atlas → sign up free
2. Create a free M0 cluster (any region)
3. **Database Access** → Add New Database User
   - Username: `hrUser`
   - Password: (generate a strong one, copy it)
   - Role: `Atlas Admin`
4. **Network Access** → Add IP Address → `0.0.0.0/0` → Confirm
5. **Clusters** → Connect → Drivers → copy the URI:
   ```
   mongodb+srv://hrUser:<password>@cluster0.xxxxx.mongodb.net/hr_onboarding
   ```
   Replace `<password>` with your actual password.

---

### Step 2: Railway (Backend API)

1. Push your project to GitHub if not already:
   ```bash
   git init
   git add .
   git commit -m "Initial HR onboarding app"
   gh repo create hr-onboarding --public --push --source=.
   # OR manually create repo at github.com and push
   ```

2. Go to https://railway.app → Login with GitHub → New Project
3. **Deploy from GitHub repo** → select `hr-onboarding`
4. Railway auto-detects Node.js. Once deployed, go to:
   - **Settings** → **Environment** → Add these variables:

   ```
   MONGODB_URI        = mongodb+srv://hrUser:pass@cluster0.xxx.mongodb.net/hr_onboarding
   JWT_SECRET         = any_long_random_string_here_min_32_chars
   SMTP_HOST          = smtp.gmail.com
   SMTP_PORT          = 587
   SMTP_USER          = yourhr@gmail.com
   SMTP_PASS          = xxxx xxxx xxxx xxxx   ← Gmail App Password
   EMAIL_FROM         = yourhr@gmail.com
   EMAIL_FROM_NAME    = HR Onboarding Portal
   HR_ADMIN_EMAIL     = hr@yourcompany.com
   COMPANY_NAME       = Your Company Name
   FRONTEND_URL       = https://your-app.netlify.app   ← fill after step 3
   PORT               = 5000
   ```

5. **Settings** → **Networking** → Generate Domain
   - Copy your Railway URL: `https://hr-onboarding-production.up.railway.app`

---

### Step 3: Netlify (Frontend)

1. Open `frontend/index.html` — find this line near the bottom:
   ```javascript
   const API_BASE = 'http://localhost:5000/api';
   ```
   Replace with your Railway URL:
   ```javascript
   const API_BASE = 'https://hr-onboarding-production.up.railway.app/api';
   ```

2. Open `frontend/admin/dashboard.html` — find:
   ```javascript
   const API = 'http://localhost:5000/api';
   ```
   Replace with the same Railway URL:
   ```javascript
   const API = 'https://hr-onboarding-production.up.railway.app/api';
   ```

3. **Option A — Drag & Drop (fastest):**
   - Go to https://app.netlify.com/drop
   - Drag your entire `frontend/` folder onto the page
   - Done! Copy the Netlify URL (e.g. `https://rainbow-unicorn.netlify.app`)

4. **Option B — GitHub (auto-deploy on push):**
   ```bash
   # In Railway dashboard, set FRONTEND_URL to your Netlify URL
   ```
   - Netlify → New site → Import from Git → select your repo
   - Build settings:
     - Base directory: (leave blank)
     - Publish directory: `frontend`
   - Deploy site

5. Go back to Railway → Environment → update `FRONTEND_URL` to your Netlify URL.

✅ **Done! Your app is live.**
- Employee form: `https://your-app.netlify.app`
- Admin dashboard: `https://your-app.netlify.app/admin/dashboard.html`
- Default login: `admin@hrportal.com` / `Admin@1234`

---

## Option B — Self-Host with Docker (VPS)
**Best for:** Full control, company intranet, production use
**Cost:** ~$6–12/month (DigitalOcean, Hetzner, Linode)

---

### Step 1: Provision a VPS

**DigitalOcean** (recommended):
1. Go to https://digitalocean.com → Create Droplet
2. Choose: Ubuntu 24.04 LTS, Basic plan, $6/month (1 GB RAM)
3. Add your SSH key, create the droplet
4. Note your server IP (e.g. `143.198.12.34`)

**Hetzner** (cheapest):
1. Go to https://hetzner.com/cloud → New Server
2. Choose: CX11, Ubuntu 24.04 → Create
3. Note your server IP

---

### Step 2: Connect & Install Docker

```bash
# SSH into your server
ssh root@YOUR_SERVER_IP

# Install Docker
curl -fsSL https://get.docker.com | sh

# Install Docker Compose
apt-get install -y docker-compose-plugin

# Verify
docker --version
docker compose version
```

---

### Step 3: Upload Project to Server

**From your local machine:**
```bash
# Copy project to server (excluding node_modules)
rsync -avz --exclude='node_modules' --exclude='.git' \
  ./hr-onboarding-v2/ root@YOUR_SERVER_IP:/opt/hr-onboarding/
```

Or clone from GitHub:
```bash
# On the server
git clone https://github.com/yourusername/hr-onboarding.git /opt/hr-onboarding
```

---

### Step 4: Create Environment File

```bash
# On the server
cd /opt/hr-onboarding
cp backend/.env.example backend/.env
nano backend/.env
```

Fill in all values, then create a root `.env` for Docker Compose:

```bash
cat > .env << 'EOF'
JWT_SECRET=your_very_long_random_secret_here
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=yourhr@gmail.com
SMTP_PASS=xxxx xxxx xxxx xxxx
EMAIL_FROM=yourhr@gmail.com
EMAIL_FROM_NAME=HR Onboarding Portal
HR_ADMIN_EMAIL=hr@yourcompany.com
COMPANY_NAME=Your Company Name
FRONTEND_URL=http://YOUR_SERVER_IP
EOF
```

---

### Step 5: Update API URL in Frontend

```bash
# Replace localhost with your server IP in both HTML files
sed -i "s|http://localhost:5000/api|http://YOUR_SERVER_IP/api|g" \
  frontend/index.html \
  frontend/admin/dashboard.html
```

---

### Step 6: Launch with Docker Compose

```bash
cd /opt/hr-onboarding

# Build and start all services (MongoDB + Backend + Nginx)
docker compose up -d --build

# Check all containers are running
docker compose ps

# View logs
docker compose logs -f backend
```

Expected output:
```
NAME          STATUS     PORTS
hr_mongo      running    27017/tcp
hr_backend    running    5000/tcp
hr_nginx      running    0.0.0.0:80->80/tcp
```

✅ **Your app is live at:** `http://YOUR_SERVER_IP`

---

### Step 7 (Optional): Add a Domain + HTTPS

```bash
# Install Certbot for free SSL
apt-get install -y certbot

# Stop nginx temporarily
docker compose stop nginx

# Get SSL certificate
certbot certonly --standalone -d yourdomain.com -d www.yourdomain.com

# Copy certs
mkdir -p nginx/ssl
cp /etc/letsencrypt/live/yourdomain.com/fullchain.pem nginx/ssl/
cp /etc/letsencrypt/live/yourdomain.com/privkey.pem nginx/ssl/

# Update nginx.conf to use HTTPS (port 443)
# Then restart
docker compose up -d nginx
```

---

### Docker Management Commands

```bash
# Start all services
docker compose up -d

# Stop all services
docker compose down

# Restart just the backend
docker compose restart backend

# View live logs
docker compose logs -f

# Update after code changes
git pull
docker compose up -d --build backend

# Backup MongoDB data
docker exec hr_mongo mongodump --out /tmp/backup
docker cp hr_mongo:/tmp/backup ./mongo-backup-$(date +%Y%m%d)
```

---

## Option C — Local Development

```bash
# 1. Start MongoDB locally
mongod --dbpath /data/db

# 2. Start backend
cd backend
cp .env.example .env   # fill in values
npm install
npm start

# 3. Open frontend
open frontend/index.html
open frontend/admin/dashboard.html
```

---

## Gmail App Password Setup

Required for email notifications to work:

1. Go to https://myaccount.google.com/security
2. Enable **2-Step Verification** (required)
3. Go to **App passwords** (search for it in the page)
4. Select app: **Mail** → Select device: **Other** → name it "HR Portal"
5. Copy the 16-character password
6. Paste it as `SMTP_PASS` in your `.env` (with spaces is fine: `xxxx xxxx xxxx xxxx`)

---

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `Cannot connect to MongoDB` | Check `MONGODB_URI` in `.env`; ensure Atlas IP whitelist includes `0.0.0.0/0` |
| `Email not sending` | Check `SMTP_PASS` is App Password, not Gmail password |
| `CORS error in browser` | Ensure `API_BASE` in HTML files matches your backend URL exactly |
| `Admin login fails` | Check backend logs: `docker compose logs backend`; DB might not have seeded yet |
| `File upload fails` | Check `client_max_body_size` in nginx.conf; default is 50MB |
| `Railway build fails` | Check `railway.json` exists; ensure `backend/package.json` has a `start` script |
| `Docker port 80 in use` | `sudo lsof -i :80` to find conflict; stop Apache/existing Nginx first |

---

## Quick Reference URLs

After deployment:

| What | URL |
|------|-----|
| Employee onboarding form | `https://your-domain.com` |
| HR Admin Dashboard | `https://your-domain.com/admin/dashboard.html` |
| API Health Check | `https://your-railway-url.up.railway.app/api/health` |
| Default admin login | `admin@hrportal.com` / `Admin@1234` |
