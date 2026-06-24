# schemas.py - Pydantic schemas for request/response validation
from pydantic import BaseModel, EmailStr, Field, field_validator
from datetime import date
from typing import Optional

class PatientBase(BaseModel):
    """Base patient schema with common fields"""
    full_name: str = Field(..., min_length=1, max_length=255, description="Patient's full name")
    date_of_birth: date = Field(..., description="Patient's date of birth (YYYY-MM-DD)")
    email: EmailStr = Field(..., description="Patient's email address")
    glucose: float = Field(..., gt=0, description="Glucose level (must be positive)")
    haemoglobin: float = Field(..., gt=0, description="Haemoglobin level (must be positive)")
    cholesterol: float = Field(..., gt=0, description="Cholesterol level (must be positive)")

    @field_validator('date_of_birth')
    @classmethod
    def validate_dob(cls, v):
        """Validate that date of birth is not in the future"""
        if v > date.today():
            raise ValueError('Date of birth cannot be in the future')
        return v

class PatientCreate(PatientBase):
    """Schema for creating a new patient"""
    pass

class PatientUpdate(BaseModel):
    """Schema for updating a patient (all fields optional)"""
    full_name: Optional[str] = Field(None, min_length=1, max_length=255)
    date_of_birth: Optional[date] = None
    email: Optional[EmailStr] = None
    glucose: Optional[float] = Field(None, gt=0)
    haemoglobin: Optional[float] = Field(None, gt=0)
    cholesterol: Optional[float] = Field(None, gt=0)

    @field_validator('date_of_birth')
    @classmethod
    def validate_dob(cls, v):
        """Validate that date of birth is not in the future"""
        if v and v > date.today():
            raise ValueError('Date of birth cannot be in the future')
        return v

class PatientResponse(PatientBase):
    """Schema for patient response"""
    id: int
    remarks: Optional[str] = None

    class Config:
        from_attributes = True  # Allow ORM model to be converted to this schema
