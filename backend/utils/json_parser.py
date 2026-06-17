import json

def extract_json(text: str) -> dict:
    """Extracts a JSON object from a string that might contain markdown backticks or extra text."""
    try:
        start = text.find('{')
        end = text.rfind('}')
        if start != -1 and end != -1:
            json_str = text[start:end+1]
            return json.loads(json_str)
        return json.loads(text)
    except Exception as e:
        print(f"JSON EXTRACTION ERROR: {e}. Text: {text[:200]}...")
        raise e
