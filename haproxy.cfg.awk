function fail(message) {
    print "ROUTES: " message > "/dev/stderr"
    exit 1
}

function hostname(value,    labels, count, label, i) {
    if (length(value) > 253) return 0
    count = split(value, labels, /[.]/)
    if (!count) return 0
    for (i = 1; i <= count; i++) {
        label = labels[i]
        if (length(label) > 63 ||
            label !~ /^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$/) return 0
    }
    return 1
}

function add_route(sni, endpoint,    parts, port) {
    sni = tolower(sni)
    if (!hostname(sni) || sni !~ /[.]/) fail("invalid SNI: " sni)
    if (endpoint ~ /^\[[0-9A-Fa-f:.]+\]:[0-9]+$/ && split(endpoint, parts, /\]:/) == 2 && parts[1] ~ /:/) {
        parts[1] = parts[1] "]"
    } else if (split(endpoint, parts, ":") != 2 || !hostname(parts[1])) {
        fail("expected host:port or [IPv6]:port for " sni)
    }
    if (parts[2] !~ /^[0-9]+$/ || length(parts[2]) > 5) fail("invalid port for " sni)
    port = parts[2] + 0
    if (port < 1 || port > 65535) fail("invalid port for " sni)
    if (sni in seen) fail("duplicate SNI: " sni)

    seen[sni] = 1
    domains[++route_count] = sni
    addresses[route_count] = parts[1] ":" port
}

BEGIN {
    line_count = split(ENVIRON["ROUTES"], lines, /\n/)
    for (line = 1; line <= line_count; line++) {
        route = lines[line]
        sub(/^[[:space:]]+/, "", route)
        sub(/[[:space:]]+$/, "", route)
        if (route == "" || route ~ /^#/) continue
        if (split(route, fields, "=") != 2) fail("expected sni=host:port on line " line)
        add_route(fields[1], fields[2])
    }

    gallery = ENVIRON["GALLERY_DOMAIN"]
    if (gallery != "") add_route(gallery, "127.0.0.1:8443")
    if (!route_count) fail("add at least one route or enable the gallery")

    print "global\n    log stdout format raw local0"
    print "\ndefaults\n    log global\n    mode tcp\n    option tcplog"
    print "    timeout connect 5s\n    timeout client 5m\n    timeout server 5m"
    print "\nfrontend relayone_tcp\n    bind 0.0.0.0:443"
    print "    tcp-request inspect-delay 5s"
    print "    tcp-request content accept if { req.ssl_hello_type 1 }"
    for (i = 1; i <= route_count; i++)
        printf "    use_backend %s if { req.ssl_sni -i %s }\n", domains[i], domains[i]
    for (i = 1; i <= route_count; i++)
        printf "\nbackend %s\n    server node %s\n", domains[i], addresses[i]
}
