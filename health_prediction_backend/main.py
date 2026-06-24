# main.py - FastAPI backend application
from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from typing import List
from datetime import date

# Import our modules
from database import engine, get_db, Base
from models import Patient
from schemas import PatientCreate, PatientUpdate, PatientResponse

# ==================== SETUP ====================
# Create FastAPI app
app = FastAPI(
    title="Health Prediction API",
    description="A FastAPI backend for health prediction and patient management",
    version="1.0.0"
)

# Enable CORS for Flutter app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow all origins for development
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Create all tables in the database
Base.metadata.create_all(bind=engine)

# ==================== HEALTH PREDICTION FUNCTION ====================
def predict_health(glucose: float, haemoglobin: float, cholesterol: float) -> str:
    """
    AI/ML prediction function to assess health status based on health metrics.
    
    Args:
        glucose: Blood glucose level
        haemoglobin: Haemoglobin level
        cholesterol: Cholesterol level
    
    Returns:
        str: Health prediction result
    """
    # Check for diabetes risk
    if glucose > 140:
        return "Risk of Diabetes"
    
    # Check for high cholesterol risk
    if cholesterol > 200:
        return "High Cholesterol Risk"
    
    # Check for low hemoglobin
    if haemoglobin < 12:
        return "Low Hemoglobin"
    
    # All metrics are normal
    return "Healthy"

# ==================== API ENDPOINTS ====================

@app.get("/", tags=["Health Check"])
def read_root():
    """Root endpoint - health check"""
    return {
        "message": "Health Prediction API is running",
        "status": "ok",
        "docs": "/docs"
    }

@app.post("/patients", response_model=PatientResponse, status_code=status.HTTP_201_CREATED, tags=["Patients"])
def create_patient(patient: PatientCreate, db: Session = Depends(get_db)):
    """
    Create a new patient record.
    
    - **full_name**: Patient's full name (required)
    - **date_of_birth**: Patient's date of birth (YYYY-MM-DD format, required)
    - **email**: Patient's email address (must be valid, required)
    - **glucose**: Blood glucose level (positive number, required)
    - **haemoglobin**: Haemoglobin level (positive number, required)
    - **cholesterol**: Cholesterol level (positive number, required)
    """
    
    # Check if email already exists
    existing_patient = db.query(Patient).filter(Patient.email == patient.email).first()
    if existing_patient:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email already exists"
        )
    
    # Generate health prediction
    remarks = predict_health(patient.glucose, patient.haemoglobin, patient.cholesterol)
    
    # Create new patient record
    db_patient = Patient(
        full_name=patient.full_name,
        date_of_birth=patient.date_of_birth,
        email=patient.email,
        glucose=patient.glucose,
        haemoglobin=patient.haemoglobin,
        cholesterol=patient.cholesterol,
        remarks=remarks
    )
    
    # Save to database
    db.add(db_patient)
    db.commit()
    db.refresh(db_patient)
    
    return db_patient

@app.get("/patients", response_model=List[PatientResponse], tags=["Patients"])
def get_all_patients(db: Session = Depends(get_db)):
    """
    Retrieve all patient records from the database.
    Returns a list of all patients with their health information and predictions.
    """
    patients = db.query(Patient).all()
    return patients

@app.get("/patients/{patient_id}", response_model=PatientResponse, tags=["Patients"])
def get_patient(patient_id: int, db: Session = Depends(get_db)):
    """
    Retrieve a specific patient record by ID.
    
    - **patient_id**: The unique identifier of the patient (path parameter)
    """
    patient = db.query(Patient).filter(Patient.id == patient_id).first()
    
    if not patient:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient with ID {patient_id} not found"
        )
    
    return patient

@app.put("/patients/{patient_id}", response_model=PatientResponse, tags=["Patients"])
def update_patient(patient_id: int, patient_update: PatientUpdate, db: Session = Depends(get_db)):
    """
    Update a patient record.
    
    - **patient_id**: The unique identifier of the patient (path parameter)
    - Only include fields you want to update in the request body
    """
    patient = db.query(Patient).filter(Patient.id == patient_id).first()
    
    if not patient:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient with ID {patient_id} not found"
        )
    
    # Check if new email already exists (and is different from current email)
    if patient_update.email and patient_update.email != patient.email:
        existing_patient = db.query(Patient).filter(Patient.email == patient_update.email).first()
        if existing_patient:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Email already exists"
            )
    
    # Update fields
    update_data = patient_update.dict(exclude_unset=True)
    
    for field, value in update_data.items():
        setattr(patient, field, value)
    
    # Regenerate health prediction if health metrics are updated
    if any(field in update_data for field in ['glucose', 'haemoglobin', 'cholesterol']):
        remarks = predict_health(patient.glucose, patient.haemoglobin, patient.cholesterol)
        patient.remarks = remarks
    
    # Save to database
    db.add(patient)
    db.commit()
    db.refresh(patient)
    
    return patient

@app.delete("/patients/{patient_id}", status_code=status.HTTP_204_NO_CONTENT, tags=["Patients"])
def delete_patient(patient_id: int, db: Session = Depends(get_db)):
    """
    Delete a patient record by ID.
    
    - **patient_id**: The unique identifier of the patient to delete
    """
    patient = db.query(Patient).filter(Patient.id == patient_id).first()
    
    if not patient:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient with ID {patient_id} not found"
        )
    
    # Delete from database
    db.delete(patient)
    db.commit()
    
    return None

# ==================== ADDITIONAL ENDPOINTS ====================

@app.get("/patients/predict/{patient_id}", tags=["Patients"])
def get_prediction(patient_id: int, db: Session = Depends(get_db)):
    """
    Get health prediction for a specific patient.
    Returns the AI/ML health assessment based on the patient's metrics.
    """
    patient = db.query(Patient).filter(Patient.id == patient_id).first()
    
    if not patient:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Patient with ID {patient_id} not found"
        )
    
    prediction = predict_health(patient.glucose, patient.haemoglobin, patient.cholesterol)
    
    return {
        "patient_id": patient.id,
        "full_name": patient.full_name,
        "glucose": patient.glucose,
        "haemoglobin": patient.haemoglobin,
        "cholesterol": patient.cholesterol,
        "prediction": prediction
    }

# Run the app with: uvicorn main:app --reload --host 0.0.0.0 --port 8000
