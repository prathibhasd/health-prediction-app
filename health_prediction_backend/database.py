# database.py - Database connection and session management
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, declarative_base

# PostgreSQL connection string
# Make sure to replace YOUR_PASSWORD with your actual PostgreSQL password
DATABASE_URL = "postgresql://postgres:plasma123@localhost:5432/plasmagen_2026"

# Create engine with echo=True for debugging (set to False in production)
engine = create_engine(DATABASE_URL, echo=False)

# Create session factory
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

# Base class for models
Base = declarative_base()

# Dependency to get database session
def get_db():
    """
    Dependency function to provide database session to API routes.
    Usage: def my_route(db: Session = Depends(get_db))
    """
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
