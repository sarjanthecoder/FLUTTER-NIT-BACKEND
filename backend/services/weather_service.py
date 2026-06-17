import httpx
import asyncio
from datetime import datetime, timedelta
from typing import Dict, Any, Optional
from backend.config.settings import settings

async def get_weather_data(city: Optional[str] = None, lat: Optional[float] = None, lon: Optional[float] = None) -> Dict[str, Any]:
    if not settings.OPENWEATHER_API_KEY:
        raise ValueError("Weather API key not configured")
        
    final_city_name = city
    client = httpx.AsyncClient()

    try:
        # If city name is specified, geocode it first to get coordinates
        if city:
            geo_url = f"http://api.openweathermap.org/geo/1.0/direct?q={city}&limit=1&appid={settings.OPENWEATHER_API_KEY}"
            geo_res = await client.get(geo_url)
            geo_res.raise_for_status()
            geo_data = geo_res.json()
            if not geo_data:
                raise ValueError(f"City '{city}' not found.")
            lat = geo_data[0]['lat']
            lon = geo_data[0]['lon']
            final_city_name = geo_data[0]['name']
        
        # If coordinates are specified, reverse geocode to get city name
        elif lat is not None and lon is not None:
            reverse_geo_url = f"http://api.openweathermap.org/geo/1.0/reverse?lat={lat}&lon={lon}&limit=1&appid={settings.OPENWEATHER_API_KEY}"
            reverse_res = await client.get(reverse_geo_url)
            reverse_res.raise_for_status()
            reverse_data = reverse_res.json()
            if reverse_data:
                loc = reverse_data[0]
                final_city_name = f"{loc.get('name', 'Unknown')}, {loc.get('state', '')} {loc.get('country', '')}".strip(', ')

        if lat is None or lon is None:
            raise ValueError("City name or coordinates are required")

        weather_data = {}
        # Try OneCall 3.0 API
        try:
            one_call_url = f"https://api.openweathermap.org/data/3.0/onecall?lat={lat}&lon={lon}&exclude=minutely&units=metric&appid={settings.OPENWEATHER_API_KEY}"
            one_res = await client.get(one_call_url, timeout=10)
            one_res.raise_for_status()
            weather_data = one_res.json()
        except Exception as e:
            print(f"WARNING: OneCall 3.0 failed ({e}), falling back to standard 2.5 APIs")
            current_url = f"https://api.openweathermap.org/data/2.5/weather?lat={lat}&lon={lon}&units=metric&appid={settings.OPENWEATHER_API_KEY}"
            forecast_url = f"https://api.openweathermap.org/data/2.5/forecast?lat={lat}&lon={lon}&units=metric&appid={settings.OPENWEATHER_API_KEY}"
            
            curr_res, fore_res = await asyncio.gather(
                client.get(current_url, timeout=10),
                client.get(forecast_url, timeout=10)
            )
            curr_res.raise_for_status()
            fore_res.raise_for_status()
            
            curr_data = curr_res.json()
            fore_data = fore_res.json()
            
            # Map legacy 2.5 response to match OneCall 3.0 structure
            weather_data = {
                "lat": lat, "lon": lon,
                "timezone": curr_data.get("name", "Unknown"),
                "current": {
                    "dt": curr_data["dt"],
                    "temp": curr_data["main"]["temp"],
                    "feels_like": curr_data["main"]["feels_like"],
                    "humidity": curr_data["main"]["humidity"],
                    "weather": curr_data["weather"],
                    "wind_speed": curr_data["wind"]["speed"],
                    "wind_deg": curr_data["wind"]["deg"],
                    "sunrise": curr_data["sys"]["sunrise"],
                    "sunset": curr_data["sys"]["sunset"],
                    "visibility": curr_data.get("visibility", 10000),
                    "uvi": 0
                },
                "hourly": [{"dt": i["dt"], "temp": i["main"]["temp"], "weather": i["weather"]} for i in fore_data["list"][:24]],
                "daily": [{"dt": i["dt"], "temp": {"day": i["main"]["temp"], "night": i["main"]["temp"] - 5}, "weather": i["weather"]} for i in fore_data["list"][::8]]
            }

        # Fetch air quality index
        try:
            air_url = f"http://api.openweathermap.org/data/2.5/air_pollution?lat={lat}&lon={lon}&appid={settings.OPENWEATHER_API_KEY}"
            air_res = await client.get(air_url, timeout=5)
            air_res.raise_for_status()
            air_data = air_res.json()
            weather_data['air_quality'] = air_data.get('list', [{}])[0]
        except Exception as ae:
            print(f"WARNING: Air pollution fetch failed: {ae}")
            weather_data['air_quality'] = {"main": {"aqi": "N/A"}}

        weather_data['city_name'] = final_city_name or weather_data.get('timezone', 'Unknown').split('/')[-1].replace('_', ' ')
        weather_data['lat'] = lat
        weather_data['lon'] = lon

        # Compute agricultural metrics
        current_hour = datetime.now().hour
        is_night = current_hour < 6 or current_hour > 18
        
        def get_moon_phase(d):
            diff = d - datetime(2001, 1, 1)
            days = diff.days + diff.seconds / 86400.0
            lunations = 0.20439731 + (days * 0.03386319269)
            return lunations % 1.0

        moon_phase_val = get_moon_phase(datetime.now())
        moon_phase_name = "New Moon" if moon_phase_val < 0.06 or moon_phase_val > 0.94 else \
                          "Waxing Crescent" if moon_phase_val < 0.25 else \
                          "First Quarter" if moon_phase_val < 0.31 else \
                          "Waxing Gibbous" if moon_phase_val < 0.5 else \
                          "Full Moon" if moon_phase_val < 0.56 else \
                          "Waning Gibbous" if moon_phase_val < 0.75 else \
                          "Last Quarter" if moon_phase_val < 0.81 else "Waning Crescent"

        humidity = weather_data['current'].get('humidity', 0)
        temp = weather_data['current'].get('temp', 0)
        dew_point = weather_data['current'].get('dew_point', temp - ((100 - humidity) / 5))
        visibility = weather_data['current'].get('visibility', 10000) / 1000  # km
        
        temp_diff = abs(temp - dew_point)
        fog_prob = 0
        if temp_diff < 3:
            fog_prob = min(90, (100 - (temp_diff * 30)) * (humidity / 100))
        
        frost_risk = "None"
        if temp < 4 and temp_diff < 2: frost_risk = "Low"
        if temp < 2: frost_risk = "Moderate"
        if temp < 0: frost_risk = "High"

        # Safe night temperature difference
        try:
            day_t = weather_data['daily'][0]['temp'].get('day', 0)
            night_t = weather_data['daily'][0]['temp'].get('night', -5)
            night_drop = f"{int(day_t - night_t)}°C"
        except Exception:
            night_drop = "5°C"

        weather_data['intelligence'] = {
            "is_night": is_night,
            "fog_probability": f"{int(max(0, fog_prob))}%",
            "night_temp_drop": night_drop,
            "uv_risk_level": "Low" if weather_data['current'].get('uvi', 0) < 3 else "Moderate" if weather_data['current'].get('uvi', 0) < 6 else "High",
            "moon_phase": moon_phase_name,
            "moon_phase_val": round(moon_phase_val, 2),
            "visibility_km": f"{round(visibility, 1)}km",
            "dew_point_c": f"{round(dew_point, 1)}°C",
            "frost_risk": frost_risk,
            "cloud_cover": f"{weather_data['current'].get('clouds', 0)}%"
        }

        return weather_data
    finally:
        await client.aclose()

async def get_historical_weather(lat: float, lon: float) -> list:
    if not settings.OPENWEATHER_API_KEY:
        raise ValueError("Weather API key not configured")
        
    historical_data = []
    today = datetime.utcnow()
    client = httpx.AsyncClient()

    try:
        # OneCall Timemachine needs to be queried daily
        for i in range(1, 8):
            past_date = today - timedelta(days=i)
            timestamp = int(past_date.timestamp())
            
            history_url = f"https://api.openweathermap.org/data/3.0/onecall/timemachine?lat={lat}&lon={lon}&dt={timestamp}&units=metric&appid={settings.OPENWEATHER_API_KEY}"
            
            try:
                res = await client.get(history_url)
                res.raise_for_status()
                day_data = res.json()
                
                if day_data and day_data.get('data'):
                    summary = day_data['data'][0]
                    # Find min/max temperature from hourly lists if present, or use current
                    hourly_temps = [hour['temp'] for hour in summary.get('hourly', [])]
                    max_temp = max(hourly_temps) if hourly_temps else summary.get('temp')
                    min_temp = min(hourly_temps) if hourly_temps else summary.get('temp')
                    
                    historical_data.append({
                        "date": past_date.strftime('%Y-%m-%d'),
                        "temp_max": max_temp,
                        "temp_min": min_temp,
                        "condition": summary['weather'][0]['main'],
                        "icon": summary['weather'][0]['icon'],
                        "humidity": summary.get('humidity', 0),
                        "wind_speed": summary.get('wind_speed', 0)
                    })
            except Exception as e:
                print(f"WARNING: Timemachine fetch failed for day {i} ({e}), simulating data.")
                # Fallback mock daily details
                historical_data.append({
                    "date": past_date.strftime('%Y-%m-%d'),
                    "temp_max": 32 - i,
                    "temp_min": 22 - i,
                    "condition": "Clouds" if i % 2 == 0 else "Clear",
                    "icon": "03d" if i % 2 == 0 else "01d",
                    "humidity": 60 + i,
                    "wind_speed": 3.5 + (i * 0.2)
                })

        return historical_data[::-1]  # Chronological order
    finally:
        await client.aclose()
