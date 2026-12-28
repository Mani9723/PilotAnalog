import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

class PilotView extends WatchUi.WatchFace {

    // --------------------------------------------------
    // Display configuration
    // --------------------------------------------------

    const CX = 88;
    const CY = 88;
    const FG = Graphics.COLOR_WHITE;
    const BG = Graphics.COLOR_BLACK;
    const DEG_TO_RAD = 0.01745329252;

    // Analog hands
    const HOUR_LENGTH = 48;
    const HOUR_WIDTH = 6;
    const MINUTE_LENGTH = 74;
    const MINUTE_WIDTH = 4;

    // Dial geometry
    const EDGE_RADIUS = 87.0;
    const CORNER_RADIUS = 133.0;
    const ORBIT_INSET = 6;

    // Cardinal markers
    const CARDINAL_LENGTH = 22;
    const CARDINAL_WIDTH = 5;
    const CARDINAL_OFFSET = 4;

    // Hour markers
    const HOUR_MARKER_LENGTH = 17;
    const HOUR_MARKER_WIDTH = 6;

    // Minute markers
    const MINUTE_MARKER_LENGTH = 5;
    const MINUTE_MARKER_WIDTH = 1;

    // Cache intervals in seconds
    const WEATHER_INTERVAL = 900;
    const SOLAR_INTERVAL = 1800;
    const MAX_WEATHER_AGE = 10800;
    const CACHE_KEY = "pilot.sun.v1";

    // --------------------------------------------------
    // Cached state
    // --------------------------------------------------

    private var _lastWeather = -1;
    private var _lastLocation = -1;
    private var _lastOrbit = -1;
    private var _lastLayout = -1;

    // Mini dial
    private var _subX = 137;
    private var _subY = 38;
    private var _subRadius = 30;

    private var _days as Array<String> = [
        "SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"
    ];

    // Dial markers
    private var _markers as Array<Array<Number> > = [];

    // 12 o'clock sword marker
    private var _markerTip as Array<Graphics.Point2D> = [
    [CX - 6, 20] as Graphics.Point2D,
    [CX + 5, 20] as Graphics.Point2D,
    [CX, 30] as Graphics.Point2D
];
    // Reusable hand polygon
    private var _points as Array<Array<Number> > = [
        [0, 0] as Array<Number>,
        [0, 0] as Array<Number>,
        [0, 0] as Array<Number>,
        [0, 0] as Array<Number>,
        [0, 0] as Array<Number>
    ];

    // Solar cache
    // [0] Latitude x 100
    // [1] Longitude x 100
    // [2] Date YYYYMMDD
    // [3] Yesterday's sunset
    // [4] Today's sunrise
    // [5] Today's sunset
    // [6] Tomorrow's sunrise

    private var _solarCache as Array<Number> = [0, 0, 0, 0, 0, 0, 0];

    private var _haveLocation = false;
    private var _isNight = false;
    private var _orbitAvailable = false;
    private var _sunX = 0;
    private var _sunY = 0;
    private var _nextEvent = 0;
    private var _eventTime = "";

    // Weather
    private var _temperature = "--";
    private var _icon = 9;
    private var _tempWidth = 0;

    // Garmin weather condition mapping
    // 0 Clear, 1 Partly cloudy, 2 Cloudy, 3 Rain, 4 Snow
    // 5 Thunderstorm, 6 Mixed, 7 Fog, 8 Wind, 9 Unknown

    private var _icons as Array<Number> = [
        0, 1, 2, 3, 4, 8, 5, 6, 7, 7,
        6, 3, 5, 3, 3, 3, 4, 4, 6, 6,
        2, 6, 1, 1, 3, 3, 3, 3, 5, 7,
        7, 3, 8, 7, 6, 7, 8, 7, 7, 7,
        0, 8, 8, 4, 6, 3, 4, 6, 4, 6,
        6, 6, 1, 9
    ];

    // Adaptive positioning
    private var _solarX = 88;
    private var _solarY = 52;

    // Cached hand trigonometry
    private var _hourSin = 0.0;
    private var _hourCos = 1.0;
    private var _minuteSin = 0.0;
    private var _minuteCos = 1.0;

    // --------------------------------------------------
    // Initialization
    // --------------------------------------------------

    function initialize() {
        WatchFace.initialize();

        var saved = Storage.getValue(CACHE_KEY);

        if (saved instanceof Array) {
            var cached = saved as Array<Number>;

            if (cached.size() == 7) {
                _solarCache = cached;
                _haveLocation = true;
            }
        }
    }

    function onLayout(dc as Dc) as Void {
        var box = WatchUi.getSubscreen();

        if (box != null && box.x != null && box.y != null) {
            _subX = box.x + box.width / 2;
            _subY = box.y + box.height / 2;
            _subRadius = box.width / 2;
        }

        if (_markers.size() == 0) {
            buildMarkers();
        }

        _lastLayout = -1;
        _lastOrbit = -1;
    }

    function onShow() as Void {
        _lastLayout = -1;
    }

    // --------------------------------------------------
    // Main update
    // --------------------------------------------------

    function onUpdate(dc as Dc) as Void {
        var now = Time.now();
        var seconds = now.value();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var minuteStamp = seconds / 60;

        // Recalculate dynamic information once per minute
        if (_lastLayout != minuteStamp) {
            var dateKey = info.year * 10000 + info.month * 100 + info.day;
            var weatherStamp = seconds / WEATHER_INTERVAL;

            if (_lastWeather != weatherStamp) {
                updateWeather(seconds);
                _lastWeather = weatherStamp;
            }

            if (_haveLocation && _solarCache[2] != dateKey) {
                calculateSolarEvents(seconds, info, dateKey);
            }

            updateSolarOrbit(seconds);

            var hourAngle = ((info.hour % 12) * 30.0 + info.min * 0.5) * DEG_TO_RAD;
            var minuteAngle = info.min * 6.0 * DEG_TO_RAD;

            _hourSin = Math.sin(hourAngle);
            _hourCos = Math.cos(hourAngle);
            _minuteSin = Math.sin(minuteAngle);
            _minuteCos = Math.cos(minuteAngle);

            updatePositions(dc);

            _lastLayout = minuteStamp;
        }

        // Always redraw the entire display
        dc.clearClip();
        dc.setColor(FG, BG);
        dc.clear();

        drawDial(dc);

        if (_nextEvent != 0) {
            drawSolarEvent(dc);
        }

        drawWeather(dc);
        drawHands(dc);

        // Mini dial must always render last
        drawDate(dc, info.day_of_week - 1, info.day);
    }

    // --------------------------------------------------
    // Mathematical utilities
    // --------------------------------------------------

    private function absValue(value) {
        return value < 0 ? -value : value;
    }

    private function maximum(a, b) {
        return a > b ? a : b;
    }

    // --------------------------------------------------
    // Dial geometry
    // --------------------------------------------------

    private function getBoundaryRadius(s, c) {
        var absX = absValue(s);
        var absY = absValue(c);

        var edgeRadius = EDGE_RADIUS / maximum(absX, absY);
        var cornerRadius = CORNER_RADIUS / (absX + absY);

        return edgeRadius < cornerRadius ? edgeRadius : cornerRadius;
    }

    private function buildMarkers() {
        _markers = [];

        for (var i = 0; i < 60; i++) {

            // Skip 12 o'clock and mini dial area
            if (i == 0 || (i >= 4 && i <= 11)) {
                continue;
            }

            var angle = i * 6 * DEG_TO_RAD;
            var s = Math.sin(angle);
            var c = Math.cos(angle);
            var r = getBoundaryRadius(s, c);

            if (i % 15 == 0) {
                // Double cardinal markers
                addMarker(s, c, r - CARDINAL_LENGTH, r, -CARDINAL_OFFSET, CARDINAL_WIDTH);
                addMarker(s, c, r - CARDINAL_LENGTH, r, CARDINAL_OFFSET, CARDINAL_WIDTH);

            } else if (i % 5 == 0) {
                // Hour markers
                addMarker(s, c, r - HOUR_MARKER_LENGTH, r, 0, HOUR_MARKER_WIDTH);

            } else {
                // Minute markers
                addMarker(s, c, r - MINUTE_MARKER_LENGTH, r, 0, MINUTE_MARKER_WIDTH);
            }
        }
    }

    private function addMarker(s, c, inner, outer, offset, width) {
        var x1 = CX + Math.round(inner * s + offset * c).toNumber();
        var y1 = CY + Math.round(-inner * c + offset * s).toNumber();
        var x2 = CX + Math.round(outer * s + offset * c).toNumber();
        var y2 = CY + Math.round(-outer * c + offset * s).toNumber();

        _markers.add([x1, y1, x2, y2, width] as Array<Number>);
    }

    // --------------------------------------------------
    // Analog dial
    // --------------------------------------------------

    private function drawDial(dc as Dc) as Void {
        dc.setColor(FG, BG);

        var count = _markers.size();

        for (var i = 0; i < count; i++) {
            var marker = _markers[i];

            dc.setPenWidth(marker[4]);
            dc.drawLine(marker[0], marker[1], marker[2], marker[3]);
        }

        dc.setPenWidth(1);

        // 12 o'clock sword marker
        dc.fillRectangle(CX - 6, 1, 12, 20);
        dc.fillPolygon(_markerTip);

        dc.setColor(BG, BG);
        dc.fillRectangle(CX - 3, 4, 6, 14);

        dc.setColor(FG, BG);
    }

    // --------------------------------------------------
    // Analog hands
    // --------------------------------------------------

    private function drawHands(dc) {
        drawSword(dc, _hourSin, _hourCos, HOUR_LENGTH, HOUR_WIDTH, true);
        drawSword(dc, _minuteSin, _minuteCos, MINUTE_LENGTH, MINUTE_WIDTH, false);

        // Center pivot
        dc.setColor(FG, BG);
        dc.fillCircle(CX, CY, 8);

        dc.setColor(BG, BG);
        dc.fillCircle(CX, CY, 3);
    }

    private function drawSword(dc, s, c, length, width, hollow) {
        fillSword(dc, s, c, length + 3, width + 2, BG);
        fillSword(dc, s, c, length, width, FG);

        if (hollow) {
            fillSword(dc, s, c, length - 5, 2, BG);
        }
    }

    private function fillSword(dc, s, c, length, width, color) {
        setVertex(0, s, c, -6, width);
        setVertex(1, s, c, length - 10, width);
        setVertex(2, s, c, length, 0);
        setVertex(3, s, c, length - 10, -width);
        setVertex(4, s, c, -6, -width);

        dc.setColor(color, BG);
        dc.fillPolygon(_points);
    }

    private function setVertex(index, s, c, along, across) {
        _points[index][0] = CX + Math.round(along * s + across * c).toNumber();
        _points[index][1] = CY + Math.round(across * s - along * c).toNumber();
    }

    // --------------------------------------------------
    // Weather and cached location
    // --------------------------------------------------

    private function updateWeather(seconds) {
        var weather = Weather.getCurrentConditions();

        _temperature = "--";
        _icon = 9;

        if (weather == null) {
            return;
        }

        var observed = weather.observationTime;

        if (observed != null && seconds - observed.value() > MAX_WEATHER_AGE) {
            return;
        }

        // Read cached weather coordinates without activating GPS
        var locationStamp = seconds / SOLAR_INTERVAL;

        if (_lastLocation != locationStamp) {
            var location = weather.observationLocationPosition;

            if (location != null) {
                var coordinates = location.toDegrees();
                var latitude = Math.round(coordinates[0] * 100).toNumber();
                var longitude = Math.round(coordinates[1] * 100).toNumber();

                // Invalidate solar calculations when location changes
                if (!_haveLocation || latitude != _solarCache[0] || longitude != _solarCache[1]) {
                    _solarCache[0] = latitude;
                    _solarCache[1] = longitude;
                    _solarCache[2] = 0;
                    _haveLocation = true;
                }

                _lastLocation = locationStamp;
            }
        }

        if (weather.temperature == null) {
            return;
        }

        var temp = weather.temperature;

        // Respect the watch's temperature preference
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
            temp = temp * 1.8 + 32;
        }

        _temperature = Math.round(temp).toNumber().toString();

        var condition = weather.condition;

        if (condition != null && condition >= 0 && condition < _icons.size()) {
            _icon = _icons[condition];
        }
    }

    // --------------------------------------------------
    // Solar event calculations
    // --------------------------------------------------

    private function getEpoch(moment) {
        if (moment == null) {
            return 0;
        }

        return moment.value();
    }

    private function calculateSolarEvents(seconds, info, dateKey) {
        var location = new Position.Location({
            :latitude => _solarCache[0] / 100.0,
            :longitude => _solarCache[1] / 100.0,
            :format => :degrees
        });

        // Anchor calculations around local noon
        var noon = seconds + (12 - info.hour) * 3600 - info.min * 60 - info.sec;

        var yesterday = new Time.Moment(noon - 86400);
        var today = new Time.Moment(noon);
        var tomorrow = new Time.Moment(noon + 86400);

        _solarCache[3] = getEpoch(Weather.getSunset(location, yesterday));
        _solarCache[4] = getEpoch(Weather.getSunrise(location, today));
        _solarCache[5] = getEpoch(Weather.getSunset(location, today));
        _solarCache[6] = getEpoch(Weather.getSunrise(location, tomorrow));
        _solarCache[2] = dateKey;

        _lastOrbit = -1;

        // Persist solar data across watch face restarts
        try {
            Storage.setValue(CACHE_KEY, _solarCache);
        } catch (ex) {
            // Continue using RAM if persistent storage is unavailable
        }
    }

    // --------------------------------------------------
    // 360-degree solar orbit
    // --------------------------------------------------

    private function updateSolarOrbit(seconds) {
        if (!_haveLocation) {
            return;
        }

        var sunrise = _solarCache[4];
        var sunset = _solarCache[5];
        var startTime = sunrise;
        var endTime = sunset;

        if (seconds < sunrise) {
            // Yesterday's sunset to today's sunrise
            startTime = _solarCache[3];
            endTime = sunrise;

        } else if (seconds >= sunset) {
            // Today's sunset to tomorrow's sunrise
            startTime = sunset;
            endTime = _solarCache[6];
        }

        var orbitStamp = seconds / SOLAR_INTERVAL;

        // Update at half-hour intervals and solar transitions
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

        var sampleTime = seconds - (seconds % SOLAR_INTERVAL);

        if (sampleTime < startTime) {
            sampleTime = startTime;
        }

        var progress = (sampleTime - startTime).toFloat() / (endTime - startTime);

        // Sun travels clockwise across the upper semicircle
        // Moon travels clockwise across the lower semicircle
        var angle = ((_isNight ? 90.0 : 270.0) + progress * 180.0) * DEG_TO_RAD;
        var radius = _subRadius - ORBIT_INSET;

        _sunX = _subX + Math.round(radius * Math.sin(angle)).toNumber();
        _sunY = _subY - Math.round(radius * Math.cos(angle)).toNumber();

        _orbitAvailable = true;
    }
    // --------------------------------------------------
    // Adaptive positioning
    // --------------------------------------------------

    private function updatePositions(dc as Dc) as Void {
        _tempWidth = dc.getTextWidthInPixels(_temperature, Graphics.FONT_SMALL) + 8;
        _solarX = CX;
        _solarY = 52;
    }

    // --------------------------------------------------
    // Sunrise and sunset display
    // --------------------------------------------------

    private function drawSolarEvent(dc) {
        var x = _solarX;
        var y = _solarY;
        var direction = _isNight ? 1 : -1;

        // Half sun
        dc.setColor(FG, BG);
        dc.fillCircle(x, y - 2, 7);

        dc.setColor(BG, BG);
        dc.fillRectangle(x - 8, y - 1, 17, 8);

        // Horizon and rays
        dc.setColor(FG, BG);
        dc.setPenWidth(2);
        dc.drawLine(x - 11, y, x + 11, y);
        dc.drawLine(x - 9, y - 6, x - 11, y - 8);
        dc.drawLine(x + 9, y - 6, x + 11, y - 8);

        // Sunrise or sunset arrow
        var tip = y - 14 - 2 * direction;

        dc.drawLine(x, y - 14 + 4 * direction, x, tip);
        dc.drawLine(x - 4, tip + 4 * direction, x, tip);
        dc.drawLine(x + 4, tip + 4 * direction, x, tip);
        dc.setPenWidth(1);

        drawCenteredText(dc, x, y + 12, Graphics.FONT_XTINY, _eventTime);
    }

    // --------------------------------------------------
    // Mini dial and solar tracker
    // --------------------------------------------------

    private function drawDate(dc, weekday, day) {

        dc.setColor(BG, BG);
        dc.fillCircle(_subX, _subY, _subRadius);

        dc.setColor(FG, BG);
        dc.setPenWidth(2);

        if (_orbitAvailable) {
            dc.drawCircle(_subX, _subY, _subRadius - ORBIT_INSET);
            dc.setPenWidth(1);

            // Clear the orbit behind the moving icon
            dc.setColor(BG, BG);
            dc.fillCircle(_sunX, _sunY, 8);

            if (_isNight) {
                drawMoon(dc, _sunX, _sunY, 5);
            } else {
                drawSun(dc, _sunX, _sunY, 3);
            }
        }

        drawCenteredText(dc, _subX, _subY - 8, Graphics.FONT_XTINY, _days[weekday]);
        drawCenteredText(dc, _subX, _subY + 8, Graphics.FONT_SMALL, day.toString());
    }

    // --------------------------------------------------
    // Sun and moon icons
    // --------------------------------------------------

    private function drawSun(dc, x, y, radius) {
        dc.setColor(FG, BG);
        dc.fillCircle(x, y, radius);

        var p = radius + 2;
        var q = radius * 2;
        var a = radius + 1;
        var b = radius + 2;

        dc.drawLine(x - p, y, x - q, y);
        dc.drawLine(x + p, y, x + q, y);
        dc.drawLine(x, y - p, x, y - q);
        dc.drawLine(x, y + p, x, y + q);

        dc.drawLine(x - a, y - a, x - b, y - b);
        dc.drawLine(x + a, y - a, x + b, y - b);
        dc.drawLine(x - a, y + a, x - b, y + b);
        dc.drawLine(x + a, y + a, x + b, y + b);
    }

    private function drawMoon(dc, x, y, radius) {
        dc.setColor(FG, BG);
        dc.fillCircle(x, y, radius);

        dc.setColor(BG, BG);
        dc.fillCircle(x + radius * 2 / 3, y - radius / 3, radius);

        dc.setColor(FG, BG);
    }

    // --------------------------------------------------
    // Weather display
    // --------------------------------------------------

    private function drawWeather(dc) {
        
        var x = CX - (_tempWidth + 4) / 2;
        var y = 126;

        dc.setColor(FG, BG);
        dc.setPenWidth(1);

        // Clear or partly cloudy
        if (_icon == 0 || _icon == 1) {
            var sx = _icon == 1 ? x - 5 : x;
            var sy = _icon == 1 ? y - 4 : y;

            if (_isNight) {
                drawMoon(dc, sx, sy, 8);
            } else {
                drawSun(dc, sx, sy, 5);
            }
        }

        // Cloud-based conditions
        if (_icon == 1 || _icon == 2 || _icon == 3 || _icon == 5 || _icon == 6) {
            var cloudY = y + (_icon == 1 ? 5 : (_icon == 2 ? 1 : -3));

            drawCloud(dc, x, cloudY);
        }

        dc.setColor(FG, BG);
        dc.setPenWidth(2);

        if (_icon == 3 || _icon == 6) {
            // Rain or mixed precipitation
            dc.drawLine(x - 6, y + 6, x - 9, y + 12);
            dc.drawLine(x + 8, y + 6, x + 5, y + 12);

            if (_icon == 6) {
                dc.fillCircle(x, y + 9, 2);
            } else {
                dc.drawLine(x + 1, y + 6, x - 2, y + 12);
            }

        } else if (_icon == 4) {
            drawSnow(dc, x, y);

        } else if (_icon == 5) {
            // Thunderstorm
            dc.drawLine(x + 2, y + 4, x - 3, y + 8);
            dc.drawLine(x - 3, y + 8, x + 3, y + 8);
            dc.drawLine(x + 3, y + 8, x - 2, y + 13);

        } else if (_icon == 7 || _icon == 8) {
            // Fog or wind
            dc.drawLine(x - 11, y - 6, x + 7, y - 6);
            dc.drawLine(x - 13, y, x + 13, y);
            dc.drawLine(x - 11, y + 6, x + 7, y + 6);

            if (_icon == 8) {
                dc.drawCircle(x + 7, y - 9, 3);
                dc.drawCircle(x + 7, y + 9, 3);
            }

        } else if (_icon == 9) {
            drawCenteredText(dc, x, y, Graphics.FONT_SMALL, "?");
        }

        dc.setPenWidth(1);

        var tempX = CX + 17;
        var tempY = 126;

        drawCenteredText(dc, tempX - 4, tempY, Graphics.FONT_SMALL, _temperature);

        dc.setColor(FG, BG);
        dc.drawCircle(tempX + _tempWidth / 2 - 4, tempY - 6, 3);
    }

    private function drawCloud(dc, x, y) {
        // Draw black outline followed by white cloud
        for (var k = 2; k >= 0; k -= 2) {
            dc.setColor(k == 2 ? BG : FG, BG);
            dc.fillCircle(x - 8, y + 1, 5 + k);
            dc.fillCircle(x, y - 3, 7 + k);
            dc.fillCircle(x + 8, y + 1, 5 + k);
        }

        dc.fillRectangle(x - 8, y, 17, 7);
    }

    private function drawSnow(dc, x, y) {
        dc.setColor(FG, BG);
        dc.setPenWidth(2);

        dc.drawLine(x, y - 11, x, y + 11);
        dc.drawLine(x - 10, y - 6, x + 10, y + 6);
        dc.drawLine(x - 10, y + 6, x + 10, y - 6);
        dc.drawLine(x - 4, y - 8, x, y - 5);
        dc.drawLine(x + 4, y - 8, x, y - 5);
        dc.drawLine(x - 4, y + 8, x, y + 5);
        dc.drawLine(x + 4, y + 8, x, y + 5);

        dc.setPenWidth(1);
    }

    // --------------------------------------------------
    // Text utility
    // --------------------------------------------------

    private function drawCenteredText(dc, x, y, font, text) {
        dc.setColor(FG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - dc.getFontHeight(font) / 2, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }
}