import QtQuick
import Quickshell.Io
import "../../components" as C
import "../../services" as Services

C.Label {
    id: forecast
    property string report: ""
    property string requestedCity: Services.State.city
    text: !Services.State.city ? "Weather · Set a city in Settings" : ("Weather · " + (report || "Loading " + Services.State.city + "…"))
    onRequestedCityChanged: refresh()
    Component.onCompleted: refresh()

    function refresh() {
        report = "";
        geo.running = false;
        weather.running = false;
        if (!requestedCity) return;
        geo.command = ["curl", "-fsS", "--max-time", "8", "--get", "--data-urlencode",
            "name=" + requestedCity, "--data", "count=1", "https://geocoding-api.open-meteo.com/v1/search"];
        geo.running = true;
    }
    Process {
        id: geo
        stdout: StdioCollector {
            id: locations
        }
        onExited: code => {
            try {
                const place = code === 0 ? JSON.parse(locations.text).results?.[0] : null;
                if (!place || !isFinite(place.latitude) || !isFinite(place.longitude)) throw Error();
                weather.location = [place.name, place.country].filter(Boolean).join(", ");
                weather.command = ["curl", "-fsS", "--max-time", "8",
                    "https://api.open-meteo.com/v1/forecast?latitude=" + Number(place.latitude)
                    + "&longitude=" + Number(place.longitude) + "&current=temperature_2m,apparent_temperature"];
                weather.running = true;
            } catch (_) { forecast.report = "City unavailable"; }
        }
    }
    Process {
        id: weather
        property string location
        stdout: StdioCollector { id: readings }
        onExited: code => {
            try {
                if (code !== 0) throw Error();
                const current = JSON.parse(readings.text).current;
                forecast.report = location + " · " + current.temperature_2m + " °C (feels " + current.apparent_temperature + " °C)";
            } catch (_) { forecast.report = "Forecast unavailable"; }
        }
    }
}
