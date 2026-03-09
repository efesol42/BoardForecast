import requests
import json

headers = {'Origin':'https://www.mgm.gov.tr', 'Referer':'https://www.mgm.gov.tr/', 'User-Agent':'Mozilla/5.0'}
r = requests.get('https://servis.mgm.gov.tr/web/tahminler/gunluk?istno=91410', headers=headers)
print("Kartalkaya (91410):", r.text)

r2 = requests.get('https://servis.mgm.gov.tr/web/tahminler/gunluk?istno=18174', headers=headers)
print("Kartalkaya alternate (18174):", r2.text)

r3 = requests.get('https://servis.mgm.gov.tr/web/tahminler/gunluk?istno=91618', headers=headers)
print("Uludag (91618):", r3.text[:200])
