import requests
import json

headers = {'Origin':'https://www.mgm.gov.tr', 'Referer':'https://www.mgm.gov.tr/', 'User-Agent':'Mozilla/5.0'}
endpoints = [
    'https://servis.mgm.gov.tr/web/sondurumlar/kar',
    'https://servis.mgm.gov.tr/web/merkezler/kayak',
    'https://servis.mgm.gov.tr/web/kayakmerkezleri',
    'https://servis.mgm.gov.tr/api/sondurumlar/kar'
]

for url in endpoints:
    r = requests.get(url, headers=headers)
    print(f"{url} -> {r.status_code}")
    if r.status_code == 200:
        print(r.text[:200])
