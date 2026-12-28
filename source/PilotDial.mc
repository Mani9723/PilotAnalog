import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class PilotDial {

    private var _markers as Array<Array<Number> > = [];

    private var _markerTip as Array<Graphics.Point2D> = [
        [PilotConfig.CX - 6, 20] as Graphics.Point2D,
        [PilotConfig.CX + 5, 20] as Graphics.Point2D,
        [PilotConfig.CX, 30] as Graphics.Point2D
    ];

    private var _points as Array<Graphics.Point2D> = [
        [0, 0] as Graphics.Point2D,
        [0, 0] as Graphics.Point2D,
        [0, 0] as Graphics.Point2D,
        [0, 0] as Graphics.Point2D,
        [0, 0] as Graphics.Point2D
    ];

    private var _hourSin = 0.0;
    private var _hourCos = 1.0;
    private var _minuteSin = 0.0;
    private var _minuteCos = 1.0;

    function initialize() {
        buildMarkers();
    }

    // Calculate hand angles once per minute.
    function update(hour as Number, minute as Number) as Void {
        var hourAngle = ((hour % 12) * 30.0 + minute * 0.5) * PilotConfig.DEG_TO_RAD;
        var minuteAngle = minute * 6.0 * PilotConfig.DEG_TO_RAD;

        _hourSin = Math.sin(hourAngle);
        _hourCos = Math.cos(hourAngle);
        _minuteSin = Math.sin(minuteAngle);
        _minuteCos = Math.cos(minuteAngle);
    }

    // Dial geometry

    private function getBoundaryRadius(s, c) {
        var absX = s < 0 ? -s : s;
        var absY = c < 0 ? -c : c;

        var edgeRadius = PilotConfig.EDGE_RADIUS / (absX > absY ? absX : absY);
        var cornerRadius = PilotConfig.CORNER_RADIUS / (absX + absY);

        return edgeRadius < cornerRadius ? edgeRadius : cornerRadius;
    }

    private function buildMarkers() as Void {
        for (var i = 1; i < 60; i++) {

            // Reserve the secondary display area.
            if (i >= 4 && i <= 11) {
                continue;
            }

            var angle = i * 6 * PilotConfig.DEG_TO_RAD;
            var s = Math.sin(angle);
            var c = Math.cos(angle);
            var r = getBoundaryRadius(s, c);

            if (i % 15 == 0) {
                addMarker(s, c, r - PilotConfig.CARDINAL_LENGTH, r, -PilotConfig.CARDINAL_OFFSET, PilotConfig.CARDINAL_WIDTH);
                addMarker(s, c, r - PilotConfig.CARDINAL_LENGTH, r, PilotConfig.CARDINAL_OFFSET, PilotConfig.CARDINAL_WIDTH);

            } else if (i % 5 == 0) {
                addMarker(s, c, r - PilotConfig.HOUR_MARKER_LENGTH, r, 0, PilotConfig.HOUR_MARKER_WIDTH);

            } else {
                addMarker(s, c, r - PilotConfig.MINUTE_MARKER_LENGTH, r, 0, PilotConfig.MINUTE_MARKER_WIDTH);
            }
        }
    }

    private function addMarker(s, c, inner, outer, offset, width) as Void {
        var x1 = PilotConfig.CX + Math.round(inner * s + offset * c).toNumber();
        var y1 = PilotConfig.CY + Math.round(-inner * c + offset * s).toNumber();
        var x2 = PilotConfig.CX + Math.round(outer * s + offset * c).toNumber();
        var y2 = PilotConfig.CY + Math.round(-outer * c + offset * s).toNumber();

        _markers.add([x1, y1, x2, y2, width] as Array<Number>);
    }

    // Dial rendering

    function drawDial(dc as Dc) as Void {
        dc.setColor(PilotConfig.FG, PilotConfig.BG);

        var count = _markers.size();

        for (var i = 0; i < count; i++) {
            var marker = _markers[i];

            dc.setPenWidth(marker[4]);
            dc.drawLine(marker[0], marker[1], marker[2], marker[3]);
        }

        dc.setPenWidth(1);

        // 12 o'clock sword marker.
        dc.fillRectangle(PilotConfig.CX - 6, 1, 12, 20);
        dc.fillPolygon(_markerTip);

        dc.setColor(PilotConfig.BG, PilotConfig.BG);
        dc.fillRectangle(PilotConfig.CX - 3, 4, 6, 14);

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
    }

    // Hand rendering

    function drawHands(dc as Dc) as Void {
        drawSword(dc, _hourSin, _hourCos, PilotConfig.HOUR_LENGTH, PilotConfig.HOUR_WIDTH, true);
        drawSword(dc, _minuteSin, _minuteCos, PilotConfig.MINUTE_LENGTH, PilotConfig.MINUTE_WIDTH, false);

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.fillCircle(PilotConfig.CX, PilotConfig.CY, 8);

        dc.setColor(PilotConfig.BG, PilotConfig.BG);
        dc.fillCircle(PilotConfig.CX, PilotConfig.CY, 3);
    }

    private function drawSword(dc, s, c, length, width, hollow) as Void {
        fillSword(dc, s, c, length + 3, width + 2, PilotConfig.BG);
        fillSword(dc, s, c, length, width, PilotConfig.FG);

        if (hollow) {
            fillSword(dc, s, c, length - 5, 2, PilotConfig.BG);
        }
    }

    private function fillSword(dc, s, c, length, width, color) as Void {
        setVertex(0, s, c, -6, width);
        setVertex(1, s, c, length - 10, width);
        setVertex(2, s, c, length, 0);
        setVertex(3, s, c, length - 10, -width);
        setVertex(4, s, c, -6, -width);

        dc.setColor(color, PilotConfig.BG);
        dc.fillPolygon(_points);
    }

    private function setVertex(index, s, c, along, across) as Void {
        _points[index][0] = PilotConfig.CX + Math.round(along * s + across * c).toNumber();
        _points[index][1] = PilotConfig.CY + Math.round(across * s - along * c).toNumber();
    }
}

// Shared rendering utilities.
module PilotGraphics {

    function drawCenteredText(dc as Dc, x as Number, y as Number, font as Graphics.FontType, text as String) as Void {
        dc.setColor(PilotConfig.FG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y - dc.getFontHeight(font) / 2, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    function drawSun(dc as Dc, x as Number, y as Number, radius as Number) as Void {
        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.fillCircle(x, y, radius);

        var inner = radius + 2;
        var outer = radius * 2;
        var diagonal = radius + 1;

        dc.drawLine(x - inner, y, x - outer, y);
        dc.drawLine(x + inner, y, x + outer, y);
        dc.drawLine(x, y - inner, x, y - outer);
        dc.drawLine(x, y + inner, x, y + outer);

        dc.drawLine(x - diagonal, y - diagonal, x - inner, y - inner);
        dc.drawLine(x + diagonal, y - diagonal, x + inner, y - inner);
        dc.drawLine(x - diagonal, y + diagonal, x - inner, y + inner);
        dc.drawLine(x + diagonal, y + diagonal, x + inner, y + inner);
    }

    function drawMoon(dc as Dc, x as Number, y as Number, radius as Number) as Void {
        dc.setColor(PilotConfig.FG, PilotConfig.BG);
        dc.fillCircle(x, y, radius);

        dc.setColor(PilotConfig.BG, PilotConfig.BG);
        dc.fillCircle(x + radius * 2 / 3, y - radius / 3, radius);

        dc.setColor(PilotConfig.FG, PilotConfig.BG);
    }
}
