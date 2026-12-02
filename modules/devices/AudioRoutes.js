.pragma library

function namedEntries(values) {
    if (Array.isArray(values)) return values;
    return Object.keys(values || {}).map(name => Object.assign({name: name}, values[name]));
}

function isAvailable(value) {
    return value !== false && value !== 0 && !["not available", "unavailable", "no", "false"].includes(String(value).toLowerCase());
}

function cardFor(endpoint, cards) {
    return cards.find(card => card.name === endpoint.properties?.["device.name"]
        || (endpoint.card != null && String(card.index) === String(endpoint.card))
        || (endpoint.properties?.["device.id"] != null
            && [card.index, card.properties?.["object.id"]].some(id => id != null
                && String(id) === String(endpoint.properties["device.id"]))));
}

function portDirection(port) {
    const name = port.name || "";
    const type = String(port.type || port.properties?.["port.type"] || "").toLowerCase();
    if (port.direction === "input" || /(^|[-_])input([-_]|$)/.test(name) || /mic/.test(type)) return "input";
    if (port.direction === "output" || /(^|[-_])output([-_]|$)/.test(name)
        || /head(phone|set)|speaker|hdmi/.test(type)) return "output";
    return "";
}

function glyph(endpoint, direction) {
    const label = [endpoint.name, endpoint.description, endpoint.type,
        endpoint.properties?.["device.icon_name"], endpoint.properties?.["device.bus"]].join(" ");
    if (direction === "input") return "audio-input-microphone-symbolic";
    if (/headphone|headset|bluez|bluetooth/i.test(label)) return "audio-headphones-symbolic";
    if (/hdmi|displayport/i.test(label)) return "video-display-symbolic";
    return "audio-speakers-symbolic";
}

function profileFor(card, port, direction) {
    const profiles = namedEntries(card.profiles);
    const supported = Array.isArray(port.profiles) ? port.profiles : Object.keys(port.profiles || {});
    const active = profiles.find(profile => profile.name === card.active_profile);
    const channel = direction === "output" ? "sinks" : "sources";
    const opposite = direction === "output" ? "sources" : "sinks";
    const available = profiles.filter(profile => supported.includes(profile.name)
        && profile[channel] > 0 && isAvailable(profile.available ?? profile.availability));
    return available.find(profile => profile.name === card.active_profile)
        ?? available.sort((a, b) => {
            const preserve = active?.[opposite] > 0 ? Number(b[opposite] > 0) - Number(a[opposite] > 0) : 0;
            return preserve || b.priority - a.priority;
        })[0] ?? null;
}

function choices(snapshot, direction) {
    const cards = snapshot.cards || [];
    const output = direction === "output";
    const current = output ? snapshot.info?.default_sink_name : snapshot.info?.default_source_name;
    const endpoints = (output ? snapshot.sinks : snapshot.sources) || [];
    const physical = endpoints.filter(node => output || (!node.monitor_source && !node.name.endsWith(".monitor")));
    const rows = physical.map(endpoint => {
        const card = cardFor(endpoint, cards);
        const port = namedEntries(card?.ports).find(port => port.name === endpoint.active_port)
            ?? namedEntries(endpoint.ports).find(port => port.name === endpoint.active_port);
        return {
            kind: "endpoint", name: endpoint.name,
            label: port?.description || endpoint.properties?.["node.nick"] || endpoint.description || endpoint.name,
            subtitle: port?.description ? endpoint.description || "" : card?.properties?.["device.description"] || "",
            selected: endpoint.name === current, glyph: glyph(port ?? endpoint, direction)
        };
    });
    for (const card of cards) {
        const cardEndpoints = physical.filter(endpoint => cardFor(endpoint, cards) === card);
        for (const port of namedEntries(card.ports)) {
            if (!isAvailable(port.availability ?? port.available)) continue;
            const endpoint = cardEndpoints.find(node => namedEntries(node.ports).some(item => item.name === port.name));
            if (!endpoint && portDirection(port) !== direction) continue;
            if (endpoint?.active_port === port.name) continue;
            const profile = profileFor(card, port, direction);
            if (!endpoint && !profile) continue;
            rows.push({
                kind: "port", label: port.description || port.name, port: port.name, card: card.name,
                endpoint: endpoint?.name ?? "", profile: profile?.name ?? "",
                subtitle: card.properties?.["device.description"] || card.name,
                needsProfile: !endpoint && profile?.name !== card.active_profile,
                selected: !!endpoint && endpoint.name === current && endpoint.active_port === port.name,
                glyph: glyph(port, direction)
            });
        }
    }
    return rows;
}

function hardwareProfiles(cards) {
    const matches = [];
    for (const card of cards || []) {
        for (const profile of namedEntries(card.profiles)) {
            if (!isAvailable(profile.available ?? profile.availability)) continue;
            matches.push({
                card: card.name, name: profile.name, label: profile.description || profile.name,
                glyph: glyph(card, profile.sinks ? "output" : "input"),
                subtitle: card.properties?.["device.description"] || card.name,
                selected: card.active_profile === profile.name
            });
        }
    }
    return matches;
}
