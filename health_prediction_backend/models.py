# models.py - SQLAlchemy models (Database schema)
from sqlalchemy import Column, Integer, String, Float, Date
from database import Base
from datetime import date

class Patient(Base):
    """
    Patient model representing a patient record in the database.
    Table: patients
    """
    __tablename__ = "patients"

    # Primary key
    id = Column(Integer, primary_key=True, index=True)
    
    # Patient information
    full_name = Column(String(255), nullable=False, index=True)
    date_of_birth = Column(Date, nullable=False)
    email = Column(String(255), unique=True, nullable=False, index=True)
    
    # Health metrics
    glucose = Column(Float, nullable=False)
    haemoglobin = Column(Float, nullable=False)
    cholesterol = Column(Float, nullable=False)
    
    # AI prediction result
    remarks = Column(String(255), nullable=True)

    def __repr__(self):
        return f"<Patient(id={self.id}, full_name={self.full_name}, email={self.email})>"
