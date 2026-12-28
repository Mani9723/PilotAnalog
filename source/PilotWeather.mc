import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Weather;

class PilotWeather {

    private const CLEAR = 0;
    private const PARTLY_CLOUDY = 1;
    private const CLOUDY = 2;
    private const RAIN = 3;
    private const SNOW = 4;
    private const THUNDERSTORM = 5;
    private const MIXED = 6;
    private const FOG = 7;
    private const WIND = 8;
    private const UNKNOWN = 9;

    private var _lastWeather = -1;
    private var _lastLocation = -1;

    private var _temperature = "--";
    private var _temperatureWidth = 0;
    private var _icon = UNKNOWN;

    // Garmin weather condition to internal icon mapping.
    private var _icons as Array<Number> = [
        0, 1, 2, 3, 4, 8, 5, 6, 7, 7,
        6, 3, 5, 3, 3, 3, 4, 4, 6, 6,
        2, 6, 1, 1, 3, 3, 3, 3, 5, 7,
        7, 3, 8, 7, 6, 7, 8, 7, 7, 7,
        0, 8, 8, 4, 6, 3, 4, 6, 4, 6,
        6, 6, 1, 9
    ];

    function initialize() {
    }

    // Weather retrieval

    function update(dc as Dc, seconds as Number) as Position.Location or Null {
        var weatherStamp = seconds / PilotConfig.WEATHER_INTERVAL;

        if (_lastWeather == weatherStamp) {
            return null;
        }

        _lastWeather = weatherStamp;
        _temperature = "--";
        _icon = UNKNOWN;

        var weather = Weather.getCurrentConditions();
        var location = null;

        if (weather != null) {
            var observed = weather.observationTime;

            if (observed == null || seconds - observed.value() <= PilotConfig.MAX_WEATHER_AGE) {
                var locationStamp = seconds / PilotConfig.SOLAR_INTERVAL;

                if (_lastLocation != locationStamp) {
                    location = weather.observationLocationPosition;

                    if (location != null) {
                        _lastLocation = locationStamp;
                    }
                }

                var temp = weather.temperature;

                if (temp != null) {
                    var converted = temp.toFloat();

                    if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                        converted = converted * 1.8 + 32;
                    }

                    _temperature = Math.round(converted).toNumber().toString();

                    var condition = weather.condition;

                    if (condition != null && condition >= 0 && condition < _icons.size()) {
                        _icon = _icons[condition];
                    }
                }
            }
        }

        _temperatureWidth = dc.getTextWidthInPixels(_temperature, Graphics.FONT_SMALL) + 8;

        return location;
    }

    // Weather rendering

    function drawWeather(dc as Dc, isNight as Boolean) as Void {
        var x = PilotConfig.CX - (_temperatureWidth + 4) / 2;
        var y = PilotConfig.WEATHER_Y;

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.setPenWidth(1);

        if (_icon == CLEAR || _icon == PARTLY_CLOUDY) {
            var sx = _icon == PARTLY_CLOUDY ? x - 5 : x;
            var sy = _icon == PARTLY_CLOUDY ? y - 4 : y;

            if (isNight) {
                PilotGraphics.drawMoon(dc, sx, sy, 8);
            } else {
                PilotGraphics.drawSun(dc, sx, sy, 5);
            }
        }

        if (_icon == PARTLY_CLOUDY || _icon == CLOUDY || _icon == RAIN || _icon == THUNDERSTORM || _icon == MIXED) {
            var cloudY = y + (_icon == PARTLY_CLOUDY ? 5 : (_icon == CLOUDY ? 1 : -3));

            drawCloud(dc, x, cloudY);
        }

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.setPenWidth(2);

        if (_icon == RAIN || _icon == MIXED) {
            drawRain(dc, x, y);

        } else if (_icon == SNOW) {
            drawSnow(dc, x, y);

        } else if (_icon == THUNDERSTORM) {
            drawLightning(dc, x, y);

        } else if (_icon == FOG || _icon == WIND) {
            drawFog(dc, x, y);

        } else if (_icon == UNKNOWN) {
            PilotGraphics.drawCenteredText(dc, x, y, Graphics.FONT_SMALL, "?");
        }

        dc.setPenWidth(1);
        drawTemperature(dc);
    }

    private function drawTemperature(dc as Dc) as Void {
        var x = PilotConfig.CX + PilotConfig.WEATHER_TEMP_OFFSET;
        var y = PilotConfig.WEATHER_Y;

        PilotGraphics.drawCenteredText(dc, x - 4, y, Graphics.FONT_SMALL, _temperature);

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.drawCircle(x + _temperatureWidth / 2 - 4, y - 6, PilotConfig.DEGREE_RADIUS);
    }

    // Weather icons

    private function drawCloud(dc as Dc, x as Number, y as Number) as Void {
        for (var k = 2; k >= 0; k -= 2) {
            dc.setColor(k == 2 ? PilotConfig.BG : PilotConfig.FG, PilotConfig.BG);
            dc.fillCircle(x - 8, y + 1, 5 + k);
            dc.fillCircle(x, y - 3, 7 + k);
            dc.fillCircle(x + 8, y + 1, 5 + k);
        }

        dc.fillRectangle(x - 8, y, 17, 7);
    }

    private function drawRain(dc as Dc, x as Number, y as Number) as Void {
        dc.drawLine(x - 6, y + 6, x - 9, y + 12);
        dc.drawLine(x + 8, y + 6, x + 5, y + 12);

        if (_icon == MIXED) {
            dc.fillCircle(x, y + 9, 2);
        } else {
            dc.drawLine(x + 1, y + 6, x - 2, y + 12);
        }
    }

    private function drawSnow(dc as Dc, x as Number, y as Number) as Void {
        dc.drawLine(x, y - 11, x, y + 11);
        dc.drawLine(x - 10, y - 6, x + 10, y + 6);
        dc.drawLine(x - 10, y + 6, x + 10, y - 6);
        dc.drawLine(x - 4, y - 8, x, y - 5);
        dc.drawLine(x + 4, y - 8, x, y - 5);
        dc.drawLine(x - 4, y + 8, x, y + 5);
        dc.drawLine(x + 4, y + 8, x, y + 5);
    }

    private function drawLightning(dc as Dc, x as Number, y as Number) as Void {
        dc.drawLine(x + 2, y + 4, x - 3, y + 8);
        dc.drawLine(x - 3, y + 8, x + 3, y + 8);
        dc.drawLine(x + 3, y + 8, x - 2, y + 13);
    }

    private function drawFog(dc as Dc, x as Number, y as Number) as Void {
        dc.drawLine(x - 11, y - 6, x + 7, y - 6);
        dc.drawLine(x - 13, y, x + 13, y);
        dc.drawLine(x - 11, y + 6, x + 7, y + 6);

        if (_icon == WIND) {
            dc.drawCircle(x + 7, y - 9, 3);
            dc.drawCircle(x + 7, y + 9, 3);
        }
    }
}
