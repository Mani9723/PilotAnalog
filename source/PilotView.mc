import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class PilotView extends WatchUi.WatchFace {

    private var _dial as PilotDial;
    private var _weather as PilotWeather;
    private var _solar as PilotSolar;

    private var _lastMinute = -1;

    function initialize() {
        WatchFace.initialize();

        _dial = new PilotDial();
        _weather = new PilotWeather();
        _solar = new PilotSolar();
    }

    function onLayout(dc as Dc) as Void {
        _solar.onLayout();
        _lastMinute = -1;
    }

    function onShow() as Void {
        _lastMinute = -1;
    }

    function onUpdate(dc as Dc) as Void {
        var now = Time.now();
        var seconds = now.value();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var minuteStamp = seconds / 60;

        if (_lastMinute != minuteStamp) {
            updateState(dc, seconds, info);
            _lastMinute = minuteStamp;
        }

        drawWatchFace(dc, info);
    }

    private function updateState(dc as Dc, seconds as Number, info as Gregorian.Info) as Void {
        var location = _weather.update(dc, seconds);

        if (location != null) {
            _solar.updateLocation(location);
        }

        _solar.update(seconds, info);
        _dial.update(info.hour, info.min);
    }

    private function drawWatchFace(dc as Dc, info as Gregorian.Info) as Void {
        // Native glances can invalidate the secondary display.
        // Always redraw the complete watch face.
        dc.clearClip();
        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.clear();

        _dial.drawDial(dc);
        _solar.drawSolarEvent(dc);
        _weather.drawWeather(dc, _solar.isNight());
        _dial.drawHands(dc);

        // Render the secondary display last.
        _solar.drawDate(dc, (info.day_of_week as Number) - 1, info.day);
    }
}
