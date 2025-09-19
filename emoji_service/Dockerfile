FROM python:3.11-slim

WORKDIR /app

# Copy requirements and install dependencies
COPY requirements.txt .
# Install CPU-only PyTorch explicitly to avoid pulling large CUDA wheels
RUN pip install --no-cache-dir --index-url https://download.pytorch.org/whl/cpu "torch==2.6.0" \
    && pip install --no-cache-dir -r requirements.txt

# Copy the rest of the application code, including the model file
COPY . .
