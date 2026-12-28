import Toybox.Application.Storage;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

class PilotSolar {

    // Persistent cache indexes
    private const LATITUDE = 0;
    private const LONGITUDE = 1;
    private const DATE_KEY = 2;
    private const PREVIOUS_SUNSET = 3;
    private const SUNRISE = 4;
    private const SUNSET = 5;
    private const NEXT_SUNRISE = 6;
    private const CACHE_SIZE = 7;

    private var _solarCache as Array<Number> = [0, 0, 0, 0, 0, 0, 0];

    private var _lastOrbit = -1;
    private var _haveLocation = false;
    private var _isNight = false;
    private var _orbitAvailable = false;

    private var _orbitX = 0;
    private var _orbitY = 0;
    private var _nextEvent = 0;
    private var _eventTime = "";

    private var _subX = 137;
    private var _subY = 38;
    private var _subRadius = 30;

    private var _days as Array<String> = [
        "SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"
    ];

    function initialize() {
        loadCache();
    }

    function isNight() as Boolean {
        return _isNight;
    }

    function onLayout() as Void {
        var box = WatchUi.getSubscreen();

        if (box != null && box.x != null && box.y != null) {
            _subX = box.x + box.width / 2;
            _subY = box.y + box.height / 2;
            _subRadius = box.width / 2;
        }

        _lastOrbit = -1;
    }

    // Persistent storage

    private function loadCache() as Void {
        var saved = Storage.getValue(PilotConfig.CACHE_KEY);

        if (saved instanceof Array) {
            var cached = saved as Array<Number>;

            if (cached.size() == CACHE_SIZE) {
                _solarCache = cached;
                _haveLocation = true;
            }
        }
    }

    private function saveCache() as Void {
        try {
            Storage.setValue(PilotConfig.CACHE_KEY, _solarCache);
        } catch (ex) {
            // Continue using the in-memory cache.
        }
    }

    // Location and solar updates

    function updateLocation(location as Position.Location) as Void {
        var coordinates = location.toDegrees();

        var latitude = Math.round(coordinates[0] * 100).toNumber();
        var longitude = Math.round(coordinates[1] * 100).toNumber();

        if (!_haveLocation || latitude != _solarCache[LATITUDE] || longitude != _solarCache[LONGITUDE]) {
            _solarCache[LATITUDE] = latitude;
            _solarCache[LONGITUDE] = longitude;
            _solarCache[DATE_KEY] = 0;

            _haveLocation = true;
            _lastOrbit = -1;
        }
    }

    function update(seconds as Number, info as Gregorian.Info) as Void {
        if (!_haveLocation) {
            return;
        }

        var dateKey = info.year * 10000 + (info.month as Number) * 100 + info.day;

        if (_solarCache[DATE_KEY] != dateKey) {
            calculateSolarEvents(seconds, info, dateKey);
        }

        updateSolarOrbit(seconds);
    }

    private function getEpoch(moment as Time.Moment or Null) as Number {
        return moment == null ? 0 : moment.value();
    }

    private function calculateSolarEvents(seconds as Number, info as Gregorian.Info, dateKey as Number) as Void {
        var location = new Position.Location({
            :latitude => _solarCache[LATITUDE] / 100.0,
            :longitude => _solarCache[LONGITUDE] / 100.0,
            :format => :degrees
        });

        // Anchor solar calculations around local noon.
        var noon = seconds + (12 - info.hour) * 3600 - info.min * 60 - info.sec;

        var yesterday = new Time.Moment(noon - 86400);
        var today = new Time.Moment(noon);
        var tomorrow = new Time.Moment(noon + 86400);

        _solarCache[PREVIOUS_SUNSET] = getEpoch(Weather.getSunset(location, yesterday));
        _solarCache[SUNRISE] = getEpoch(Weather.getSunrise(location, today));
        _solarCache[SUNSET] = getEpoch(Weather.getSunset(location, today));
        _solarCache[NEXT_SUNRISE] = getEpoch(Weather.getSunrise(location, tomorrow));
        _solarCache[DATE_KEY] = dateKey;

        _lastOrbit = -1;

        saveCache();
    }

    // Solar orbit

    private function updateSolarOrbit(seconds as Number) as Void {
        var sunrise = _solarCache[SUNRISE];
        var sunset = _solarCache[SUNSET];
        var startTime = sunrise;
        var endTime = sunset;

        if (seconds < sunrise) {
            startTime = _solarCache[PREVIOUS_SUNSET];
            endTime = sunrise;

        } else if (seconds >= sunset) {
            startTime = sunset;
            endTime = _solarCache[NEXT_SUNRISE];
        }

        var orbitStamp = seconds / PilotConfig.SOLAR_INTERVAL;

        if (_lastOrbit == orbitStamp && _nextEvent == endTime) {
            return;
        }

        _lastOrbit = orbitStamp;
        _orbitAvailable = false;
        _isNight = false;
        _nextEvent = 0;

        if (sunrise <= 0 || sunset <= sunrise || endTime <= seconds) {
            return;
        }

        _nextEvent = endTime;
        _isNight = seconds < sunrise || seconds >= sunset;

        var eventInfo = Gregorian.info(new Time.Moment(endTime), Time.FORMAT_SHORT);

        _eventTime = eventInfo.hour.format("%02d") + ":" + eventInfo.min.format("%02d");

        if (startTime <= 0 || startTime > seconds) {
            return;
        }

        var sampleTime = seconds - (seconds % PilotConfig.SOLAR_INTERVAL);

        if (sampleTime < startTime) {
            sampleTime = startTime;
        }

        var progress = (sampleTime - startTime).toFloat() / (endTime - startTime);

        // The sun follows the upper arc and the moon follows the lower arc.
        var angle = ((_isNight ? 90.0 : 270.0) + progress * 180.0) * PilotConfig.DEG_TO_RAD;
        var radius = _subRadius - PilotConfig.ORBIT_INSET;

        _orbitX = _subX + Math.round(radius * Math.sin(angle)).toNumber();
        _orbitY = _subY - Math.round(radius * Math.cos(angle)).toNumber();

        _orbitAvailable = true;
    }

    // Solar event rendering

    function drawSolarEvent(dc as Dc) as Void {
        if (_nextEvent == 0) {
            return;
        }

        var x = PilotConfig.CX;
        var y = PilotConfig.SOLAR_Y;
        var direction = _isNight ? 1 : -1;

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.fillCircle(x, y - 2, 7);

        dc.setColor(PilotConfig.BG, PilotConfig.BG);
        dc.fillRectangle(x - 8, y - 1, 17, 8);

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.setPenWidth(2);

        dc.drawLine(x - 11, y, x + 11, y);
        dc.drawLine(x - 9, y - 6, x - 11, y - 8);
        dc.drawLine(x + 9, y - 6, x + 11, y - 8);

        var tip = y - 14 - 2 * direction;

        dc.drawLine(x, y - 14 + 4 * direction, x, tip);
        dc.drawLine(x - 4, tip + 4 * direction, x, tip);
        dc.drawLine(x + 4, tip + 4 * direction, x, tip);

        dc.setPenWidth(1);

        PilotGraphics.drawCenteredText(dc, x, y + 12, Graphics.FONT_XTINY, _eventTime);
    }

    // Secondary display

    function drawDate(dc as Dc, weekday as Number, day as Number) as Void {
        dc.setColor(PilotConfig.BG, PilotConfig.BG);
        dc.fillCircle(_subX, _subY, _subRadius);

        if (_orbitAvailable) {
            drawOrbit(dc);
        }

        dc.setPenWidth(1);

        PilotGraphics.drawCenteredText(dc, _subX, _subY - 8, Graphics.FONT_XTINY, _days[weekday]);
        PilotGraphics.drawCenteredText(dc, _subX, _subY + 8, Graphics.FONT_SMALL, day.toString());
    }

    private function drawOrbit(dc as Dc) as Void {
        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.setPenWidth(PilotConfig.ORBIT_WIDTH);
        dc.drawCircle(_subX, _subY, _subRadius - PilotConfig.ORBIT_INSET);

        dc.setPenWidth(1);

        // Clear the orbit behind the moving icon.
        dc.setColor(PilotConfig.BG, PilotConfig.BG);
        dc.fillCircle(_orbitX, _orbitY, 8);

        if (_isNight) {
            PilotGraphics.drawMoon(dc, _orbitX, _orbitY, 5);
        } else {
            PilotGraphics.drawSun(dc, _orbitX, _orbitY, 3);
        }
    }
}
