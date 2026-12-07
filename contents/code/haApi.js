/*
 * SPDX-License-Identifier: MIT
 *
 * Home Assistant REST API client and entity control helpers for Plasma 6.
 */

.pragma library

function normalizeUrl(url) {
    if (!url) {
        return "";
    }
    return String(url).trim().replace(/\/+$/, "");
}

function getServerDisplayName(url) {
    const clean = normalizeUrl(url);
    if (!clean) {
        return "";
    }
    // Strip scheme (http://, https://, etc.)
    let host = clean.replace(/^[a-zA-Z][a-zA-Z0-9+.-]*:\/\//, "");
    // Strip path, query, or fragment
    host = host.split(/[/?#]/)[0];
    // Strip optional userinfo@
    const atIdx = host.lastIndexOf("@");
    if (atIdx !== -1) {
        host = host.slice(atIdx + 1);
    }
    // Strip port (preserving IPv6 brackets if present)
    if (host.startsWith("[")) {
        const endBracket = host.indexOf("]");
        if (endBracket !== -1) {
            host = host.slice(1, endBracket);
        }
    } else {
        host = host.replace(/:\d+$/, "");
    }
    return host.trim();
}

function getDomain(entityId) {
    if (!entityId || entityId.indexOf(".") === -1) {
        return "";
    }
    return entityId.split(".")[0].toLowerCase();
}

function request(method, baseUrl, token, path, body, onSuccess, onError) {
    const cleanUrl = normalizeUrl(baseUrl);
    if (!cleanUrl) {
        if (onError) {
            onError("Server URL is not configured.");
        }
        return;
    }
    if (!token || !String(token).trim()) {
        if (onError) {
            onError("Access token is not configured.");
        }
        return;
    }

    const xhr = new XMLHttpRequest();
    xhr.open(method, cleanUrl + path, true);
    xhr.setRequestHeader("Authorization", "Bearer " + String(token).trim());
    xhr.setRequestHeader("Content-Type", "application/json");

    xhr.onreadystatechange = function () {
        if (xhr.readyState !== XMLHttpRequest.DONE) {
            return;
        }
        if (xhr.status >= 200 && xhr.status < 300) {
            let parsed = null;
            if (xhr.responseText && xhr.responseText.length > 0) {
                try {
                    parsed = JSON.parse(xhr.responseText);
                } catch (e) {
                    if (onError) {
                        onError("Invalid JSON response from server.");
                    }
                    return;
                }
            }
            if (onSuccess) {
                onSuccess(parsed);
            }
        } else if (xhr.status === 0) {
            if (onError) {
                onError("Unable to reach Home Assistant server.");
            }
        } else if (xhr.status === 401) {
            if (onError) {
                onError("Authentication failed (401). Check your access token.");
            }
        } else if (xhr.status === 404) {
            if (onError) {
                onError("Endpoint or entity not found (404).");
            }
        } else {
            let msg = "HTTP " + xhr.status;
            try {
                const errObj = JSON.parse(xhr.responseText);
                if (errObj && errObj.message) {
                    msg += ": " + errObj.message;
                }
            } catch (e) {
                // Ignore parse error on non-JSON error body
            }
            if (onError) {
                onError(msg);
            }
        }
    };

    try {
        xhr.send(body !== undefined && body !== null ? JSON.stringify(body) : null);
    } catch (e) {
        if (onError) {
            onError("Request error: " + e.toString());
        }
    }
}

function testConnection(baseUrl, token, onSuccess, onError) {
    request("GET", baseUrl, token, "/api/", null, onSuccess, onError);
}

function fetchAllStates(baseUrl, token, onSuccess, onError) {
    request("GET", baseUrl, token, "/api/states", null, onSuccess, onError);
}

function fetchEntityState(baseUrl, token, entityId, onSuccess, onError) {
    request("GET", baseUrl, token, "/api/states/" + encodeURIComponent(entityId), null, onSuccess, onError);
}

function callService(baseUrl, token, domain, service, payload, onSuccess, onError) {
    const path = "/api/services/" + encodeURIComponent(domain) + "/" + encodeURIComponent(service);
    request("POST", baseUrl, token, path, payload, onSuccess, onError);
}

function getFriendlyName(entityConfig, stateObj) {
    if (entityConfig && entityConfig.name && String(entityConfig.name).trim().length > 0) {
        return String(entityConfig.name).trim();
    }
    if (stateObj && stateObj.attributes && stateObj.attributes.friendly_name) {
        return String(stateObj.attributes.friendly_name);
    }
    if (entityConfig && entityConfig.entityId) {
        return String(entityConfig.entityId);
    }
    if (stateObj && stateObj.entity_id) {
        return String(stateObj.entity_id);
    }
    return "Entity";
}

function getIconName(entityConfig, stateObj, isOn) {
    if (entityConfig && entityConfig.icon && String(entityConfig.icon).trim().length > 0) {
        return String(entityConfig.icon).trim();
    }
    const entityId = (entityConfig && entityConfig.entityId) || (stateObj && stateObj.entity_id) || "";
    const domain = getDomain(entityId);

    switch (domain) {
    case "light":
        return isOn ? "light-on.svg" : "light-off.svg";
    case "switch":
    case "input_boolean":
        return "switch.svg";
    case "fan":
        return "fan.svg";
    case "cover":
    case "valve":
        return isOn ? "cover-open.svg" : "cover-closed.svg";
    case "lock":
        return isOn ? "lock-open.svg" : "lock-closed.svg";
    case "climate":
        return "climate.svg";
    case "humidifier":
        return "humidifier.svg";
    case "media_player":
        return isOn ? "media-on.svg" : "media-off.svg";
    case "input_number":
    case "number":
        return "slider.svg";
    case "scene":
        return "scene.svg";
    case "script":
    case "automation":
        return "script.svg";
    case "button":
    case "input_button":
        return "button.svg";
    case "siren":
        return "siren.svg";
    default:
        return "home.svg";
    }
}

function supportsDimmableLight(attrs) {
    if (!attrs) {
        return false;
    }
    if (attrs.brightness !== undefined && attrs.brightness !== null) {
        return true;
    }
    const modes = attrs.supported_color_modes;
    if (Array.isArray(modes)) {
        const dimmableModes = ["brightness", "color_temp", "hs", "rgb", "rgbw", "rgbww", "xy"];
        for (let i = 0; i < modes.length; i++) {
            if (dimmableModes.indexOf(modes[i]) !== -1) {
                return true;
            }
        }
    }
    // Legacy supported_features bit 1 (SUPPORT_BRIGHTNESS)
    if (typeof attrs.supported_features === "number" && (attrs.supported_features & 1) !== 0) {
        return true;
    }
    return false;
}

function isEntityOn(domain, stateStr) {
    const s = String(stateStr || "").toLowerCase();
    if (domain === "lock") {
        // For locks: "unlocked" means active/open, "locked" means secured
        return s === "unlocked" || s === "unlocking";
    }
    if (domain === "cover" || domain === "valve") {
        return s === "open" || s === "opening";
    }
    if (domain === "climate") {
        return s !== "off" && s !== "unavailable" && s !== "unknown" && s !== "";
    }
    if (domain === "media_player") {
        return s !== "off" && s !== "standby" && s !== "unavailable" && s !== "unknown" && s !== "";
    }
    return s === "on";
}

function resolveControls(entityConfig, stateObj) {
    const entityId = (entityConfig && entityConfig.entityId) || (stateObj && stateObj.entity_id) || "";
    const domain = getDomain(entityId);
    const mode = (entityConfig && entityConfig.controlType) || "auto";
    const attrs = (stateObj && stateObj.attributes) || {};
    const rawState = stateObj ? String(stateObj.state) : "unknown";
    const lowerState = rawState.toLowerCase();
    const isUnavailable = !stateObj || lowerState === "unavailable" || lowerState === "unknown";

    const isOn = isEntityOn(domain, rawState);
    const isActionButton = domain === "scene" || domain === "script" || domain === "button" || domain === "input_button";

    let autoHasToggle = !isActionButton && domain !== "input_number" && domain !== "number";
    let autoHasSlider = false;
    let sliderMin = 0;
    let sliderMax = 100;
    let sliderStep = 1;
    let sliderUnit = "%";
    let sliderValue = 0;

    if (domain === "light") {
        autoHasSlider = supportsDimmableLight(attrs);
        sliderMin = 0;
        sliderMax = 100;
        sliderStep = 1;
        sliderUnit = "%";
        if (attrs.brightness !== undefined && attrs.brightness !== null) {
            sliderValue = Math.round((Number(attrs.brightness) / 255) * 100);
        } else {
            sliderValue = isOn ? 100 : 0;
        }
    } else if (domain === "fan") {
        autoHasSlider = (attrs.percentage !== undefined && attrs.percentage !== null)
            || (typeof attrs.supported_features === "number" && (attrs.supported_features & 1) !== 0);
        sliderMin = 0;
        sliderMax = 100;
        sliderStep = (typeof attrs.percentage_step === "number" && attrs.percentage_step > 0) ? attrs.percentage_step : 1;
        sliderUnit = "%";
        sliderValue = attrs.percentage !== undefined && attrs.percentage !== null
            ? Number(attrs.percentage)
            : (isOn ? 100 : 0);
    } else if (domain === "cover") {
        autoHasSlider = (attrs.current_position !== undefined && attrs.current_position !== null)
            || (typeof attrs.supported_features === "number" && (attrs.supported_features & 4) !== 0);
        sliderMin = 0;
        sliderMax = 100;
        sliderStep = 1;
        sliderUnit = "%";
        sliderValue = attrs.current_position !== undefined && attrs.current_position !== null
            ? Number(attrs.current_position)
            : (isOn ? 100 : 0);
    } else if (domain === "valve") {
        autoHasSlider = (attrs.current_position !== undefined && attrs.current_position !== null)
            || (typeof attrs.supported_features === "number" && (attrs.supported_features & 4) !== 0);
        sliderMin = 0;
        sliderMax = 100;
        sliderStep = 1;
        sliderUnit = "%";
        sliderValue = attrs.current_position !== undefined && attrs.current_position !== null
            ? Number(attrs.current_position)
            : (isOn ? 100 : 0);
    } else if (domain === "input_number" || domain === "number") {
        autoHasToggle = false;
        autoHasSlider = true;
        sliderMin = attrs.min !== undefined ? Number(attrs.min) : 0;
        sliderMax = attrs.max !== undefined ? Number(attrs.max) : 100;
        sliderStep = attrs.step !== undefined && Number(attrs.step) > 0 ? Number(attrs.step) : 1;
        sliderUnit = attrs.unit_of_measurement ? String(attrs.unit_of_measurement) : "";
        const parsed = parseFloat(rawState);
        sliderValue = isNaN(parsed) ? sliderMin : parsed;
    } else if (domain === "media_player") {
        autoHasSlider = (attrs.volume_level !== undefined && attrs.volume_level !== null)
            || (typeof attrs.supported_features === "number" && (attrs.supported_features & 4) !== 0);
        sliderMin = 0;
        sliderMax = 100;
        sliderStep = 1;
        sliderUnit = "%";
        sliderValue = attrs.volume_level !== undefined && attrs.volume_level !== null
            ? Math.round(Number(attrs.volume_level) * 100)
            : 0;
    } else if (domain === "climate") {
        autoHasSlider = attrs.temperature !== undefined && attrs.temperature !== null;
        sliderMin = attrs.min_temp !== undefined ? Number(attrs.min_temp) : 7;
        sliderMax = attrs.max_temp !== undefined ? Number(attrs.max_temp) : 35;
        sliderStep = attrs.target_temp_step !== undefined && Number(attrs.target_temp_step) > 0
            ? Number(attrs.target_temp_step)
            : 0.5;
        sliderUnit = attrs.unit_of_measurement ? String(attrs.unit_of_measurement) : "°";
        sliderValue = attrs.temperature !== undefined && attrs.temperature !== null
            ? Number(attrs.temperature)
            : sliderMin;
    } else if (domain === "humidifier") {
        autoHasSlider = attrs.humidity !== undefined && attrs.humidity !== null;
        sliderMin = attrs.min_humidity !== undefined ? Number(attrs.min_humidity) : 0;
        sliderMax = attrs.max_humidity !== undefined ? Number(attrs.max_humidity) : 100;
        sliderStep = 1;
        sliderUnit = "%";
        sliderValue = attrs.humidity !== undefined && attrs.humidity !== null
            ? Number(attrs.humidity)
            : sliderMin;
    }

    let hasToggle = autoHasToggle;
    let hasSlider = autoHasSlider;

    if (mode === "toggle") {
        hasToggle = !isActionButton;
        hasSlider = false;
    } else if (mode === "slider") {
        hasToggle = false;
        hasSlider = true;
    } else if (mode === "toggle_slider") {
        hasToggle = !isActionButton;
        hasSlider = true;
    }

    let stateText = rawState;
    if (isUnavailable) {
        stateText = stateObj ? rawState : "Not found";
    } else if (hasSlider) {
        const formatted = formatNumber(sliderValue, sliderStep) + (sliderUnit ? (sliderUnit === "%" || sliderUnit === "°" ? sliderUnit : " " + sliderUnit) : "");
        if (domain === "light" && !isOn) {
            stateText = "Off";
        } else if (domain === "climate") {
            stateText = rawState + " · " + formatted;
        } else {
            stateText = formatted;
        }
    }

    return {
        domain: domain,
        hasToggle: hasToggle,
        isActionButton: isActionButton,
        hasSlider: hasSlider,
        sliderMin: sliderMin,
        sliderMax: sliderMax,
        sliderStep: sliderStep,
        sliderUnit: sliderUnit,
        sliderValue: sliderValue,
        isOn: isOn,
        isUnavailable: isUnavailable,
        stateText: stateText
    };
}

function formatNumber(value, step) {
    if (typeof value !== "number" || isNaN(value)) {
        return "0";
    }
    if (step && step < 1) {
        const decimals = Math.min(2, Math.ceil(-Math.log10(step)));
        return value.toFixed(decimals);
    }
    return String(Math.round(value));
}

function toggleEntity(baseUrl, token, entityConfig, stateObj, targetOn, onSuccess, onError) {
    const entityId = (entityConfig && entityConfig.entityId) || (stateObj && stateObj.entity_id) || "";
    const domain = getDomain(entityId);
    const payload = { entity_id: entityId };

    if (domain === "lock") {
        callService(baseUrl, token, "lock", targetOn ? "unlock" : "lock", payload, onSuccess, onError);
    } else if (domain === "cover") {
        callService(baseUrl, token, "cover", targetOn ? "open_cover" : "close_cover", payload, onSuccess, onError);
    } else if (domain === "valve") {
        callService(baseUrl, token, "valve", targetOn ? "open_valve" : "close_valve", payload, onSuccess, onError);
    } else if (domain === "button" || domain === "input_button") {
        callService(baseUrl, token, domain, "press", payload, onSuccess, onError);
    } else if (domain === "scene" || domain === "script") {
        callService(baseUrl, token, domain, "turn_on", payload, onSuccess, onError);
    } else {
        callService(baseUrl, token, domain, targetOn ? "turn_on" : "turn_off", payload, onSuccess, onError);
    }
}

function setEntitySliderValue(baseUrl, token, entityConfig, stateObj, value, onSuccess, onError) {
    const entityId = (entityConfig && entityConfig.entityId) || (stateObj && stateObj.entity_id) || "";
    const domain = getDomain(entityId);

    if (domain === "light") {
        const pct = Math.max(0, Math.min(100, Math.round(value)));
        if (pct <= 0) {
            callService(baseUrl, token, "light", "turn_off", { entity_id: entityId }, onSuccess, onError);
        } else {
            callService(baseUrl, token, "light", "turn_on", { entity_id: entityId, brightness_pct: pct }, onSuccess, onError);
        }
    } else if (domain === "fan") {
        const pct = Math.max(0, Math.min(100, Math.round(value)));
        callService(baseUrl, token, "fan", "set_percentage", { entity_id: entityId, percentage: pct }, onSuccess, onError);
    } else if (domain === "cover") {
        const pos = Math.max(0, Math.min(100, Math.round(value)));
        callService(baseUrl, token, "cover", "set_cover_position", { entity_id: entityId, position: pos }, onSuccess, onError);
    } else if (domain === "valve") {
        const pos = Math.max(0, Math.min(100, Math.round(value)));
        callService(baseUrl, token, "valve", "set_valve_position", { entity_id: entityId, position: pos }, onSuccess, onError);
    } else if (domain === "input_number" || domain === "number") {
        callService(baseUrl, token, domain, "set_value", { entity_id: entityId, value: value }, onSuccess, onError);
    } else if (domain === "media_player") {
        const vol = Math.max(0, Math.min(1, value / 100.0));
        callService(baseUrl, token, "media_player", "volume_set", { entity_id: entityId, volume_level: vol }, onSuccess, onError);
    } else if (domain === "climate") {
        callService(baseUrl, token, "climate", "set_temperature", { entity_id: entityId, temperature: value }, onSuccess, onError);
    } else if (domain === "humidifier") {
        callService(baseUrl, token, "humidifier", "set_humidity", { entity_id: entityId, humidity: Math.round(value) }, onSuccess, onError);
    } else {
        // Fallback: treat 0 as turn_off, >0 as turn_on
        callService(baseUrl, token, domain, value > 0 ? "turn_on" : "turn_off", { entity_id: entityId }, onSuccess, onError);
    }
}

function isControllableDomain(domain) {
    const controllable = [
        "light", "switch", "fan", "cover", "lock", "climate",
        "humidifier", "media_player", "input_boolean", "input_number",
        "number", "scene", "script", "button", "input_button",
        "automation", "valve", "siren"
    ];
    return controllable.indexOf(domain) !== -1;
}
