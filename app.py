import os
import datetime
import requests
from flask import Flask, jsonify, request
from flask_cors import CORS
from sklearn.feature_extraction.text import TfidfVectorizer
from transformers import pipeline

# ------------------ CONFIG ------------------
MODEL_NAME = os.environ.get('MODEL_NAME', 'mrm8488/bert-tiny-finetuned-fake-news-detection')
NEWSAPI_KEY = os.environ.get('NEWSAPI_KEY')  # Set your NewsAPI key here or via environment

app = Flask(__name__)
CORS(app)  # Enable CORS for Flutter or other frontends

# ------------------ LOAD MODEL ------------------
print("Loading Hugging Face model... this may take a few seconds")
model = pipeline("text-classification", model=MODEL_NAME)
print("Model loaded successfully ✅")

# ------------------ CLEAN TEXT ------------------
def clean_text(text):
    """Remove URLs, special characters, extra spaces."""
    import re
    text = re.sub(r"http\S+|www\S+|https\S+", '', text, flags=re.MULTILINE)
    text = re.sub(r'\s+', ' ', text)
    return text.strip()

# ------------------ PREDICT FUNCTION ------------------
def predict_fake_news(text):
    """Predict if news is FAKE or REAL using Hugging Face transformer."""
    text = clean_text(text)
    result = model(text)[0]
    label = result['label']  # FAKE or REAL
    confidence = float(result['score'])
    verdict = "FAKE" if str(label).lower().startswith("fake") else "REAL"
    return verdict, confidence, label

# ------------------ KEYWORD EXTRACTION ------------------
def extract_keywords(text):
    """Extract top TF-IDF keywords from the news text."""
    vectorizer = TfidfVectorizer(stop_words='english', max_features=10)
    try:
        tfidf = vectorizer.fit_transform([text])
        feature_names = vectorizer.get_feature_names_out()
        scores_arr = tfidf.toarray()[0]
        top_idx = scores_arr.argsort()[::-1][:6]
        keywords = [feature_names[i] for i in top_idx if scores_arr[i] > 0]
    except Exception:
        keywords = []
    return keywords

# ------------------ /predict ENDPOINT ------------------
@app.route('/predict', methods=['POST'])
def predict():
    data = request.get_json()
    text = data.get('text', '').strip()
    if not text:
        return jsonify({'ok': False, 'msg': 'text is required'}), 400

    verdict, confidence, label_raw = predict_fake_news(text)
    keywords = extract_keywords(text)

    return jsonify({
        'ok': True,
        'verdict': verdict,
        'label_raw': label_raw,
        'confidence': round(confidence, 3),
        'keywords': keywords,
        'model_used': MODEL_NAME,
        'notes': 'Using Hugging Face transformer for real fake news predictions.'
    })

# ------------------ /breaking ENDPOINT ------------------
@app.route('/breaking', methods=['GET'])
def breaking_news():
    if NEWSAPI_KEY:
        country = request.args.get('country', 'us')
        url = f'https://newsapi.org/v2/top-headlines?country={country}&pageSize=20&apiKey={NEWSAPI_KEY}'
        try:
            r = requests.get(url, timeout=8)
            data = r.json()
            articles = data.get('articles', [])
            simplified = [
                {
                    'title': a.get('title'),
                    'source': a.get('source', {}).get('name'),
                    'url': a.get('url'),
                    'publishedAt': a.get('publishedAt')
                } for a in articles
            ]
            return jsonify({'ok': True, 'articles': simplified})
        except Exception as e:
            return jsonify({'ok': False, 'msg': 'news fetch failed', 'error': str(e)}), 500

    # fallback
    samples = [
        {'title': 'Sample trending: Technology breakthrough', 'source': 'Example News',
         'url': '', 'publishedAt': datetime.datetime.utcnow().isoformat()},
        {'title': 'Sample trending: Market moves', 'source': 'Example News',
         'url': '', 'publishedAt': datetime.datetime.utcnow().isoformat()},
    ]
    return jsonify({'ok': True, 'articles': samples})

# ------------------ /search ENDPOINT ------------------
@app.route('/search', methods=['GET'])
def search_news():
    q = request.args.get('q', '').strip()
    if not q:
        return jsonify({'ok': False, 'msg': 'query required'}), 400

    if NEWSAPI_KEY:
        url = f'https://newsapi.org/v2/everything?q={requests.utils.quote(q)}&pageSize=20&apiKey={NEWSAPI_KEY}'
        try:
            r = requests.get(url, timeout=8)
            data = r.json()
            articles = data.get('articles', [])
            simplified = [
                {
                    'title': a.get('title'),
                    'source': a.get('source', {}).get('name'),
                    'url': a.get('url'),
                    'publishedAt': a.get('publishedAt')
                } for a in articles
            ]
            return jsonify({'ok': True, 'articles': simplified})
        except Exception as e:
            return jsonify({'ok': False, 'msg': 'search failed', 'error': str(e)}), 500

    return jsonify({'ok': False, 'msg': 'no NEWSAPI_KEY configured; set NEWSAPI_KEY env var to enable search.'}), 400

# ------------------ RUN APP ------------------
if __name__ == '__main__':
    port = int(os.environ.get('PORT', '5000'))
    app.run(host='0.0.0.0', port=port, debug=True)
