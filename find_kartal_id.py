import urllib.request
import re
import json

url = "https://www.mgm.gov.tr/tahmin/kar-kalinliklari.aspx"
req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
try:
    with urllib.request.urlopen(req) as response:
        html = response.read().decode('utf-8')
        # Extract the hidden JSON data source in the HTML
        # Look for var data = [...] or similar
        matches = re.findall(r'var\s+iller\s*=\s*(\[.*?\]);', html, re.DOTALL)
        if matches:
            iller_str = matches[0]
            # Replace single quotes, unescaped keys, etc. to make valid JSON if needed
            # But normally it's JS. We can just regex search the JSON string.
            items = re.findall(r'\{[^\}]*?\}', iller_str)
            for item in items:
                if 'Kartalkaya' in item or 'bolu' in item.lower():
                    print("Found in JS:", item)
        else:
            print("No 'var iller' found in HTML.")
            # Print table rows
            rows = re.findall(r'<tr[^>]*>.*?</tr>', html, re.DOTALL | re.IGNORECASE)
            for row in rows:
                if 'kartal' in row.lower():
                    clean_row = re.sub(r'<[^>]+>', ' ', row)
                    clean_row = re.sub(r'\s+', ' ', clean_row)
                    print("Found Row:", clean_row.strip())
except Exception as e:
    print("Error:", e)
