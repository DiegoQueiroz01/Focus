import os
from datetime import timedelta

SESSION_DURATION = timedelta(days=7)
DEMO_USERNAME = os.getenv("DEMO_USERNAME", "User")
DEMO_PASSWORD = os.getenv("DEMO_PASSWORD", "")
GUEST_USERNAME = "Visitante"
DEFAULT_PAGE_SIZE = 20
MAX_PAGE_SIZE = 50
