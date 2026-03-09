import requests
import json

headers = {'Origin':'https://www.mgm.gov.tr', 'Referer':'https://www.mgm.gov.tr/', 'User-Agent':'Mozilla/5.0'}
r = requests.get('https://servis.mgm.gov.tr/web/sondurumlar/kar', headers=headers)
if r.status_code == 200:
    data = r.json()
    best_kartal = None
    best_uludag = None
    for d in data:
        name = d.get('istAd', '').lower()
        if 'kartal' in name or 'bolu' in name:
            print("Found Kartalkaya prospect:", d)
        if 'uluda' in name:
            print("Found Uludag prospect:", d)
