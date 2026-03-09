import requests
import re

url = "https://www.mgm.gov.tr/tahmin/kar-kalinliklari.aspx"
r = requests.get(url, headers={'User-Agent': 'Mozilla/5.0'})
matches = re.findall(r'<tr[^>]*>.*?Kartalkaya.*?</tr>', r.text, re.IGNORECASE | re.DOTALL)
for m in matches:
    # strip HTML tags to get pure text
    clean = re.sub(r'<[^>]+>', ' ', m)
    clean = re.sub(r'\s+', ' ', clean)
    print("Match:", clean.strip())

r3 = requests.get("https://servis.mgm.gov.tr/web/merkezler/ililce?il=Bolu", headers={'User-Agent': 'Mozilla/5.0'})
data = r3.json()
print("Bolu iller:", data)
