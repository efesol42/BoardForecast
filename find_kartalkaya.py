import requests
import re

url = 'https://www.mgm.gov.tr/tahmin/kayak-merkezleri.aspx'
r = requests.get(url, headers={'User-Agent': 'Mozilla/5.0'})
# find all dropdown options or JSON array objects
matches = re.findall(r'<option\s+value="([^"]+)">([^<]+)</option>', r.text)
for code, name in matches:
    print(f"Option: {code} - {name}")

# Also search for 'iller' or var data
scripts = re.findall(r'(var\s+[\w]+\s*=\s*.+?;)', r.text, re.DOTALL)
for s in scripts:
    if 'Kartalkaya' in s or 'kartalkaya' in s:
        print("Found JS Data:", s[:1000])

url2 = 'https://www.mgm.gov.tr/tahmin/kar-kalinliklari.aspx'
r2 = requests.get(url2, headers={'User-Agent': 'Mozilla/5.0'})
lines = r2.text.splitlines()
for i, line in enumerate(lines):
    if 'Kartalkaya' in line:
        print("Kar Kalinliklari HTML:", line)
