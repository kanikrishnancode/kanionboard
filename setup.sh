#!/bin/bash
# ═══════════════════════════════════════════════════════════════════
#  HR Onboarding App — VPS Auto-Setup Script
#  Run on a fresh Ubuntu 22.04 / 24.04 server as root:
#    curl -fsSL https://your-raw-url/setup.sh | bash
# ═══════════════════════════════════════════════════════════════════

set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'

log()     { echo -e "${GREEN}[✓]${NC} $1"; }
warn()    { echo -e "${YELLOW}[!]${NC} $1"; }
section() { echo -e "\n${CYAN}══ $1 ══${NC}"; }
error()   { echo -e "${RED}[✗] ERROR: $1${NC}"; exit 1; }

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════╗"
echo "║   HR Onboarding Portal — VPS Setup Script    ║"
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}"

# ── 0. Collect config ─────────────────────────────────────────────
section "Configuration"

read -p "  Enter your domain or server IP (e.g. hrportal.com or 143.198.x.x): " DOMAIN
read -p "  Company name: " COMPANY_NAME
read -p "  HR email address: " HR_EMAIL
read -p "  Gmail address for SMTP: " SMTP_USER
read -sp "  Gmail App Password: " SMTP_PASS; echo
read -sp "  JWT Secret (press Enter to auto-generate): " JWT_SECRET; echo
[ -z "$JWT_SECRET" ] && JWT_SECRET=$(openssl rand -hex 32) && log "Auto-generated JWT secret"

FRONTEND_URL="http://$DOMAIN"

# ── 1. System update ──────────────────────────────────────────────
section "System Update"
apt-get update -qq && apt-get upgrade -y -qq
log "System updated"

# ── 2. Install Docker ─────────────────────────────────────────────
section "Docker Installation"
if command -v docker &>/dev/null; then
  warn "Docker already installed: $(docker --version)"
else
  curl -fsSL https://get.docker.com | sh
  log "Docker installed"
fi

if command -v "docker compose" &>/dev/null || docker compose version &>/dev/null 2>&1; then
  warn "Docker Compose already available"
else
  apt-get install -y -qq docker-compose-plugin
  log "Docker Compose installed"
fi

# ── 3. Clone / copy project ───────────────────────────────────────
section "Project Setup"
INSTALL_DIR="/opt/hr-onboarding"

if [ -d "$INSTALL_DIR" ]; then
  warn "Directory $INSTALL_DIR already exists — skipping clone"
else
  # If running from local copy, just move it
  if [ -f "./docker-compose.yml" ]; then
    cp -r . "$INSTALL_DIR"
    log "Copied project to $INSTALL_DIR"
  else
    error "Run this script from the project directory (where docker-compose.yml is)"
  fi
fi

cd "$INSTALL_DIR"

# ── 4. Create .env files ──────────────────────────────────────────
section "Environment Configuration"

cat > .env << EOF
JWT_SECRET=$JWT_SECRET
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_SECURE=false
SMTP_USER=$SMTP_USER
SMTP_PASS=$SMTP_PASS
EMAIL_FROM=$SMTP_USER
EMAIL_FROM_NAME=HR Onboarding Portal
HR_ADMIN_EMAIL=$HR_EMAIL
COMPANY_NAME=$COMPANY_NAME
FRONTEND_URL=$FRONTEND_URL
EOF

cp backend/.env.example backend/.env
sed -i "s|MONGODB_URI=.*|MONGODB_URI=mongodb://hrAdmin:hrSecret123@mongo:27017/hr_onboarding?authSource=admin|" backend/.env
sed -i "s|JWT_SECRET=.*|JWT_SECRET=$JWT_SECRET|" backend/.env
sed -i "s|SMTP_USER=.*|SMTP_USER=$SMTP_USER|" backend/.env
sed -i "s|SMTP_PASS=.*|SMTP_PASS=$SMTP_PASS|" backend/.env
sed -i "s|EMAIL_FROM=.*|EMAIL_FROM=$SMTP_USER|" backend/.env
sed -i "s|HR_ADMIN_EMAIL=.*|HR_ADMIN_EMAIL=$HR_EMAIL|" backend/.env
sed -i "s|COMPANY_NAME=.*|COMPANY_NAME=$COMPANY_NAME|" backend/.env
sed -i "s|FRONTEND_URL=.*|FRONTEND_URL=$FRONTEND_URL|" backend/.env

log ".env files created"

# ── 5. Patch API URL in frontend files ────────────────────────────
section "Frontend Configuration"
sed -i "s|http://localhost:5000/api|http://$DOMAIN/api|g" \
  frontend/index.html \
  frontend/admin/dashboard.html
log "API URL updated to http://$DOMAIN/api"

# ── 6. Launch ─────────────────────────────────────────────────────
section "Docker Launch"
docker compose up -d --build
sleep 8

# ── 7. Health check ───────────────────────────────────────────────
section "Health Check"
for i in 1 2 3 4 5; do
  STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost/api/health 2>/dev/null || echo "000")
  if [ "$STATUS" = "200" ]; then
    log "API is healthy (HTTP 200)"
    break
  fi
  warn "Waiting for API... attempt $i/5"
  sleep 5
done

# ── 8. Firewall ───────────────────────────────────────────────────
section "Firewall Setup"
if command -v ufw &>/dev/null; then
  ufw allow 22/tcp   >/dev/null 2>&1
  ufw allow 80/tcp   >/dev/null 2>&1
  ufw allow 443/tcp  >/dev/null 2>&1
  ufw --force enable >/dev/null 2>&1
  log "UFW firewall configured (22, 80, 443 open)"
fi

# ── Done ──────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}"
echo "╔══════════════════════════════════════════════════════════╗"
echo "║           🎉  Setup Complete!                            ║"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║  Employee Form:   http://$DOMAIN"
echo "║  Admin Dashboard: http://$DOMAIN/admin/dashboard.html"
echo "║  API Health:      http://$DOMAIN/api/health"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║  Admin login:  admin@hrportal.com / Admin@1234          ║"
echo "║  ⚠️  Change this password immediately after login!       ║"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║  Manage:  cd /opt/hr-onboarding                         ║"
echo "║  Logs:    docker compose logs -f                        ║"
echo "║  Restart: docker compose restart                        ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"
