import requests
import json

headers = {
    'Origin': 'https://www.mgm.gov.tr',
    'Referer': 'https://www.mgm.gov.tr/',
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
}

merkez_id = 91618 # Uludag Kayak Merkezi
url_gecmis = f"https://servis.mgm.gov.tr/web/sondurumlar/gecmis?istno={merkez_id}"
r_gecmis = requests.get(url_gecmis, headers=headers)
print("Gecmis:", r_gecmis.status_code)
if r_gecmis.status_code == 200:
    try:
        print(json.dumps(r_gecmis.json(), indent=2, ensure_ascii=False))
    except Exception as e:
        print(r_gecmis.text)

# Also let's try an Open-Meteo historical request for the last 7 days.
url_om_historical = "https://archive-api.open-meteo.com/v1/archive?latitude=40.1075&longitude=29.129&start_date=2026-03-01&end_date=2026-03-07&hourly=snow_depth&timezone=auto"
r_om = requests.get(url_om_historical)
print("\nOpen-Meteo Historical:", r_om.status_code)
if r_om.status_code == 200:
    try:
        print(json.dumps(r_om.json(), indent=2, ensure_ascii=False))
    except Exception as e:
        print(r_om.text)
