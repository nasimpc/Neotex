from fastapi import FastAPI, Request
from pydantic import BaseModel
import torch
from transformers import AutoTokenizer, AutoModelForSequenceClassification
from pathlib import Path

app = FastAPI()

class TextIn(BaseModel):
    text: str

model_name = "microsoft/MiniLM-L12-H384-uncased"
tokenizer = AutoTokenizer.from_pretrained(model_name)
model = AutoModelForSequenceClassification.from_pretrained(model_name, num_labels=6)
model_path = Path(__file__).parent / "EmojifyModel.pt"
model.load_state_dict(torch.load(model_path, map_location="cpu"))
model.eval()

@app.post("/emojify")
def predict(data: TextIn):
    inputs = tokenizer(data.text, return_tensors="pt")
    with torch.no_grad():
        outputs = model(**inputs)
    prediction = torch.argmax(outputs.logits).item()
    return {"prediction": prediction}
