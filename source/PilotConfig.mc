import Toybox.Graphics;

module PilotConfig {

    // Display
    const CX = 88;
    const CY = 88;
    const FG = Graphics.COLOR_WHITE;
    const BG = Graphics.COLOR_BLACK;

    // Geometry
    const DEG_TO_RAD = 0.01745329252;
    const EDGE_RADIUS = 87.0;
    const CORNER_RADIUS = 133.0;

    // Hands
    const HOUR_LENGTH = 48;
    const HOUR_WIDTH = 6;
    const MINUTE_LENGTH = 74;
    const MINUTE_WIDTH = 4;

    // Dial markers
    const CARDINAL_LENGTH = 22;
    const CARDINAL_WIDTH = 5;
    const CARDINAL_OFFSET = 4;
    const HOUR_MARKER_LENGTH = 17;
    const HOUR_MARKER_WIDTH = 6;
    const MINUTE_MARKER_LENGTH = 5;
    const MINUTE_MARKER_WIDTH = 1;

    // Weather
    const WEATHER_Y = 126;
    const WEATHER_TEMP_OFFSET = 17;
    const DEGREE_RADIUS = 3;

    // Solar
    const SOLAR_Y = 52;
    const ORBIT_INSET = 8;
    const ORBIT_WIDTH = 2;

    // Refresh intervals (seconds)
    const WEATHER_INTERVAL = 900;
    const SOLAR_INTERVAL = 1800;
    const MAX_WEATHER_AGE = 10800;

    // Persistent storage
    const CACHE_KEY = "pilot.sun.v1";
}
