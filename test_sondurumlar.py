import requests
import json

headers = {'Origin':'https://www.mgm.gov.tr', 'Referer':'https://www.mgm.gov.tr/', 'User-Agent':'Mozilla/5.0'}
r = requests.get('https://servis.mgm.gov.tr/web/sondurumlar', headers=headers)

if r.status_code == 200:
    data = r.json()
    print("Total stations:", len(data))
    count_with_snow = 0
    uludag_found = False
    kartal_found = False
    
    for d in data:
        k = d.get('karYukseklik', -9999)
        if d.get('istNo') == 91618 or d.get('istNo') == 17676:
            uludag_found = True
            print("Uludag current data:", d)
        
        if d.get('istNo') == 91410 or d.get('istNo') == 18174:
            kartal_found = True
            print("Kartalkaya current data:", d)

        if k != -9999 and k > 0:
            count_with_snow += 1
            print(f"Station {d.get('istNo')} has snow {k}cm")
            
    print(f"\nStations with valid snow depth > 0: {count_with_snow}")
