# 🏢 HR Onboarding Portal v2.0

Full-stack HR onboarding system with MongoDB, Email Notifications, PDF Export, and Admin Dashboard.

---

## 📁 Project Structure

```
hr-onboarding-v2/
├── backend/
│   ├── models/
│   │   ├── Submission.js      ← MongoDB schema for submissions
│   │   └── Admin.js           ← Admin user model (hashed passwords)
│   ├── routes/
│   │   └── index.js           ← All API endpoints
│   ├── services/
│   │   ├── emailService.js    ← Nodemailer email templates
│   │   └── pdfService.js      ← PDFKit PDF generator
│   ├── middleware/
│   │   └── auth.js            ← JWT authentication
│   ├── uploads/               ← Uploaded files (auto-created)
│   ├── server.js              ← Express entry point
│   ├── package.json
│   └── .env.example           ← Copy to .env and fill in values
│
└── frontend/
    ├── index.html             ← Employee onboarding form (7 steps)
    └── admin/
        └── dashboard.html     ← HR Admin Dashboard
```

---

## 🚀 Quick Start

### 1. Prerequisites

- **Node.js** v18+ → https://nodejs.org
- **MongoDB** → Install locally OR use free MongoDB Atlas cloud
  - Local: https://www.mongodb.com/try/download/community
  - Atlas (cloud, free): https://www.mongodb.com/atlas

### 2. Configure Environment

```bash
cd backend
cp .env.example .env
```

Open `.env` and fill in:

```env
# MongoDB — choose one:
MONGODB_URI=mongodb://localhost:27017/hr_onboarding   # Local
MONGODB_URI=mongodb+srv://user:pass@cluster.mongodb.net/hr_onboarding  # Atlas

# Email (Gmail App Password)
SMTP_USER=your_email@gmail.com
SMTP_PASS=xxxx xxxx xxxx xxxx    # 16-char App Password

# Company details
COMPANY_NAME=Acme Corp
HR_ADMIN_EMAIL=hr@acmecorp.com
```

#### 📧 Getting Gmail App Password:
1. Google Account → Security → 2-Step Verification (enable)
2. Security → App Passwords → Generate
3. Copy the 16-character password → paste into SMTP_PASS

### 3. Install & Run Backend

```bash
cd backend
npm install
npm start
```

You'll see:
```
✅ MongoDB connected: localhost
🔑 Default admin created → admin@hrportal.com / Admin@1234
╔════════════════════════════════════════╗
║   HR Onboarding API v2.0 — Running     ║
╠════════════════════════════════════════╣
║  API:      http://localhost:5000/api   ║
╚════════════════════════════════════════╝
```

### 4. Open Frontend

Simply open the HTML files in your browser:

- **Employee Form:** `frontend/index.html`
- **Admin Dashboard:** `frontend/admin/dashboard.html`

---

## 🔐 Admin Login

Default credentials (change immediately!):
- **Email:** `admin@hrportal.com`
- **Password:** `Admin@1234`

To create additional admins, use the API:
```bash
curl -X POST http://localhost:5000/api/admin/users \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name":"Jane HR","email":"jane@company.com","password":"SecurePass@123","role":"hr_admin"}'
```

---

## 📡 API Endpoints

### Public
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/submit` | Submit onboarding form |
| GET | `/api/health` | Health check |

### Auth
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/auth/login` | Admin login → returns JWT |
| GET | `/api/auth/me` | Get current admin |

### Admin (JWT Required)
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/admin/stats` | Dashboard stats |
| GET | `/api/admin/submissions` | List with filter/search/pagination |
| GET | `/api/admin/submissions/:id` | Single submission detail |
| PATCH | `/api/admin/submissions/:id/status` | Update status + send email |
| GET | `/api/admin/submissions/:id/pdf` | Download PDF |
| DELETE | `/api/admin/submissions/:id` | Delete (super_admin only) |
| GET | `/api/admin/users` | List admin users |
| POST | `/api/admin/users` | Create admin user |

---

## 📧 Email Notifications

Three automatic emails are sent:

1. **Employee Confirmation** — sent to employee after form submission
2. **HR Notification** — sent to HR team when new submission arrives
3. **Status Update** — sent to employee when HR changes status (Approved/Rejected/etc.)

---

## 📄 PDF Export

Each submission can be exported as a formatted PDF from the Admin Dashboard.
Includes all sections: Personal, Address, Education, Employment, Bank, Declaration.

---

## 🗄️ MongoDB Atlas Setup (Free Cloud DB)

1. Go to https://www.mongodb.com/atlas
2. Create free account → Create free cluster (M0)
3. Database Access → Add User → username + password
4. Network Access → Add IP → Allow from anywhere (0.0.0.0/0)
5. Clusters → Connect → Drivers → Copy connection string
6. Paste into `.env` as `MONGODB_URI=mongodb+srv://...`

---

## 🚀 Production Deployment

### Backend → Railway (free tier)
```bash
# Install Railway CLI
npm i -g @railway/cli
railway login
railway init
railway add --database mongodb
railway up
```

### Frontend → Netlify / Vercel
Upload the `frontend/` folder to Netlify Drop: https://app.netlify.com/drop

Update `API` variable in HTML files to your Railway backend URL.

---

## 🔧 Troubleshooting

| Problem | Solution |
|---------|----------|
| MongoDB connection failed | Run `mongod` or check Atlas IP whitelist |
| Email not sending | Check SMTP_USER/SMTP_PASS, use App Password not real password |
| CORS error | Backend already has `cors: '*'` — check API URL in frontend HTML |
| PDF download fails | Ensure `pdfkit` is installed: `npm install pdfkit` |
| 401 Unauthorized | Token expired — log out and log back in |
