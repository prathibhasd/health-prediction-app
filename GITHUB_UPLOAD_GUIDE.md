# GitHub Upload Instructions

## Step 1: Create a New Repository on GitHub

1. Go to https://github.com/new
2. Enter repository name: `health-prediction-app` (or your preferred name)
3. Add description: "Full-stack Health Prediction Application with Flutter & FastAPI"
4. Choose Public or Private
5. **DO NOT** initialize with README, .gitignore, or license (we have our own)
6. Click "Create repository"

## Step 2: Copy the Repository URL

After creating the repo, GitHub will show commands. Copy your HTTPS URL:
```
https://github.com/YOUR_USERNAME/health-prediction-app.git
```

## Step 3: Add Remote and Push Code

Run these commands in PowerShell from `c:\flutter_project\plasmagen2026`:

```powershell
# Add GitHub remote
git remote add origin https://github.com/YOUR_USERNAME/health-prediction-app.git

# Rename branch to main (if needed)
git branch -M main

# Push code to GitHub
git push -u origin main
```

Replace `YOUR_USERNAME` with your actual GitHub username.

## Step 4: Verify Upload

Visit: `https://github.com/YOUR_USERNAME/health-prediction-app`

You should see:
- ✅ All source code files
- ✅ Documentation files
- ✅ .gitignore (protecting .env and credentials)
- ❌ No backend/venv folder
- ❌ No build artifacts
- ❌ No .env file

## What's Excluded (Protected)

The .gitignore file automatically excludes:
- `.env` - Database credentials
- `*.key`, `*.pem` - Security keys
- `backend/venv/` - Python virtual environment
- `health_prediction_app/build/` - Flutter build artifacts
- `node_modules/` - Dependencies
- Database files (*.db, *.sqlite)
- IDE config files
- OS-specific files

## Important: GitHub Authentication

If you get authentication errors, use one of these methods:

**Option A: Personal Access Token (Recommended)**
1. Go to: https://github.com/settings/tokens
2. Click "Generate new token (classic)"
3. Select scopes: `repo` (full control of private repositories)
4. Copy the token
5. Use token as password when prompted

**Option B: SSH Key**
1. Generate SSH key: `ssh-keygen -t ed25519 -C "your@email.com"`
2. Add public key to GitHub: https://github.com/settings/keys
3. Use SSH URL: `git@github.com:YOUR_USERNAME/health-prediction-app.git`

## After Upload

You can verify all files are safely uploaded:

```powershell
# Check git log
git log --oneline

# View remote
git remote -v

# Check status
git status
```

## Future Commits

After any changes:

```powershell
cd c:\flutter_project\plasmagen2026
git add .
git commit -m "Your commit message"
git push origin main
```

## Setup Instructions for Next Developer

Create a `SETUP.md` in GitHub repo root:

```markdown
# Setup Instructions

## Prerequisites
- Flutter SDK 3.0+
- Python 3.13+
- PostgreSQL 12+
- Node.js (optional)

## Backend Setup
1. Create Python virtual environment:
   \`\`\`bash
   cd health_prediction_backend
   python -m venv venv
   venv\Scripts\activate  # Windows
   \`\`\`

2. Install dependencies:
   \`\`\`bash
   pip install -r requirements.txt --only-binary :all:
   \`\`\`

3. Create .env file:
   \`\`\`
   DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/plasmagen_2026
   \`\`\`

4. Run backend:
   \`\`\`bash
   python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
   \`\`\`

## Frontend Setup
1. Get Flutter packages:
   \`\`\`bash
   cd ../health_prediction_app
   flutter pub get
   \`\`\`

2. Run on Chrome:
   \`\`\`bash
   flutter run -d chrome
   \`\`\`

3. Or build for Android/iOS:
   \`\`\`bash
   flutter build apk          # Android APK
   flutter build ios          # iOS app
   flutter build web          # Web app
   \`\`\`

## Database Setup
1. Create database:
   \`\`\`sql
   CREATE DATABASE plasmagen_2026 OWNER postgres;
   \`\`\`

2. Tables are auto-created when backend starts

## API Documentation
- Health check: GET http://localhost:8000/
- API docs: http://localhost:8000/docs
- ReDoc: http://localhost:8000/redoc

## Troubleshooting
See [documentation files](.) for detailed guides.
\`\`\`

---

Need help? Check the documentation files in the repo!
```
