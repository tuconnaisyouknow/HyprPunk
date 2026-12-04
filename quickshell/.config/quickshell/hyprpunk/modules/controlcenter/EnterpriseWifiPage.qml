import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.components
import qs.services
import qs.theme

// Signing in to an enterprise Wi-Fi network like eduroam, with the same fields as
// NetworkManager's own dialog. wifi-connection.py saves it and connects.
// Through edit(), the form opens on the saved settings and replaces them. A hidden
// network comes from its own page, as just a name, a security type and hidden.
ControlPage {
    id: page

    property var network: null
    // Modifying the saved profile (edit()) rather than a first connection.
    property bool editing: false
    property bool loading: false
    readonly property bool connecting: WifiProfiles.busy
    property string error: ""
    readonly property var securityOptions: {
        if (network === null)
            return [];

        if (network.security === WifiSecurityType.Wpa3SuiteB192)
            return [{
                "label": "WPA3 Enterprise",
                "keyMgmt": "wpa-eap-suite-b-192"
            }];

        if (network.security === WifiSecurityType.DynamicWep)
            return [{
                "label": "Dynamic WEP (802.1X)",
                "keyMgmt": "ieee8021x"
            }];

        if (network.security === WifiSecurityType.Leap)
            return [{
                "label": "LEAP",
                "keyMgmt": "ieee8021x",
                "leap": true
            }];

        return [{
            "label": "WPA & WPA2 Enterprise",
            "keyMgmt": "wpa-eap"
        }];
    }
    readonly property var security: securityOptions[0] || null
    readonly property bool leapSecurity: security !== null && security.leap === true
    // NetworkManager's order; WPA3 192-bit only allows TLS.
    readonly property var methods: {
        if (security !== null && security.keyMgmt === "wpa-eap-suite-b-192")
            return [{
                "label": "TLS",
                "eap": "tls"
            }];

        return [{
            "label": "TLS",
            "eap": "tls"
        }, {
            "label": "LEAP",
            "eap": "leap"
        }, {
            "label": "PWD",
            "eap": "pwd"
        }, {
            "label": "FAST",
            "eap": "fast"
        }, {
            "label": "Tunneled TLS",
            "eap": "ttls"
        }, {
            "label": "Protected EAP (PEAP)",
            "eap": "peap"
        }];
    }
    readonly property string eap: leapSecurity ? "leap" : (authSelect.current ? authSelect.current.eap : "tls")
    // Methods with a CA certificate and a domain.
    readonly property bool tunneled: eap === "peap" || eap === "ttls" || eap === "tls"
    readonly property bool userPass: eap !== "tls"
    readonly property var caFilter: ({
        "name": "DER, PEM, or PKCS#12 certificates",
        "globs": ["*.der", "*.pem", "*.crt", "*.cer", "*.p12"]
    })
    readonly property bool userCertIsPkcs12: /\.(p12|pfx)$/i.test(userCert.path)
    // Why Connect is not available yet, like the dialog's disabled button.
    readonly property string missing: {
        if (eap === "tls") {
            if (identity.text === "")
                return "missing EAP-TLS identity";

            if (userCert.path === "")
                return "no user certificate selected";

            if (!userCertIsPkcs12 && privateKey.path === "")
                return "no key selected";

        }
        if (tunneled && !noCaRequired.checked && caCert.path === "")
            return "no CA certificate selected";

        if (eap === "fast" && !pacProvisioning.checked && pacFile.path === "")
            return "missing EAP-FAST PAC file";

        if (userPass && username.text === "")
            return "missing username";

        if (userPass && password.text === "")
            return "missing password";

        return "";
    }

    function reset() {
        error = "";
        editing = false;
        loading = false;
        for (const field of [identity, anonymousIdentity, domain, caCertPassword, userCertPassword, privateKeyPassword, username, password])
            field.text = "";
        for (const chooser of [caCert, userCert, privateKey, pacFile])
            chooser.path = "";
        authSelect.currentIndex = Math.max(0, methods.findIndex((method) => {
            return method.eap === "peap";
        }));
        peapVersion.currentIndex = 0;
        peapInner.currentIndex = 0;
        ttlsInner.currentIndex = 0;
        fastInner.currentIndex = 0;
        fastProvisioning.currentIndex = 0;
        noCaRequired.checked = false;
        pacProvisioning.checked = true;
        showPassword.checked = false;
        for (const select of [authSelect, peapVersion, peapInner, ttlsInner, fastInner, fastProvisioning])
            select.expanded = false;
    }

    // A new network to sign in to, from the list or a hidden one ({ name, security,
    // hidden }). Once connected, you land on the networks.
    function ask(network) {
        page.network = network;
        reset();
        stack.push(pageName);
    }

    // A saved network, from the saved profile (wifi-connection.py --read). Once
    // connected, you're back on its details. An answer for a network you've left since
    // is dropped, or another's settings would fill the form.
    function edit(network) {
        page.network = network;
        stack.push(pageName);
        reset();
        editing = true;
        loading = true;
        WifiProfiles.read(network.name, (settings) => {
            if (page.network !== network)
                return ;

            loading = false;
            if (settings !== null)
                prefill(settings);
            else
                error = "Could not read the saved settings";
        });
    }

    // Selects the first option of a FormSelect matching key: value.
    function choose(target, key, value, eap) {
        const index = target.options.findIndex((option) => {
            return option[key] === value && (eap === undefined || (option.eap === true) === eap);
        });
        if (index >= 0)
            target.currentIndex = index;

    }

    function prefill(values) {
        choose(authSelect, "eap", values.eap);
        identity.text = values.eap === "tls" ? values.identity || "" : "";
        username.text = values.eap !== "tls" ? values.identity || "" : "";
        password.text = values.password || "";
        anonymousIdentity.text = values.anonymousIdentity || "";
        domain.text = values.domain || "";
        caCert.path = values.caCert || "";
        caCertPassword.text = values.caCertPassword || "";
        // Saved without a CA certificate: the box was checked.
        noCaRequired.checked = (values.eap === "peap" || values.eap === "ttls" || values.eap === "tls") && !values.caCert;
        userCert.path = values.clientCert || "";
        userCertPassword.text = values.clientCertPassword || "";
        privateKey.path = values.privateKey && values.privateKey !== values.clientCert ? values.privateKey : "";
        privateKeyPassword.text = values.privateKeyPassword || "";
        pacFile.path = values.pacFile || "";
        choose(peapVersion, "value", values.peapVersion || "");
        choose(peapInner, "value", values.phase2Auth);
        choose(fastInner, "value", values.phase2Auth);
        if (values.phase2AuthEap)
            choose(ttlsInner, "value", values.phase2AuthEap, true);
        else if (values.phase2Auth)
            choose(ttlsInner, "value", values.phase2Auth, false);
        if (values.fastProvisioning !== undefined) {
            pacProvisioning.checked = values.fastProvisioning !== "0";
            choose(fastProvisioning, "value", values.fastProvisioning);
        }
    }

    function request() {
        const values = {
            "ssid": network.name,
            "keyMgmt": security.keyMgmt,
            "eap": eap
        };
        if (eap === "tls") {
            values.identity = identity.text;
            values.clientCert = userCert.path;
            values.clientCertPassword = userCertPassword.text;
            values.privateKey = userCertIsPkcs12 && privateKey.path === "" ? userCert.path : privateKey.path;
            values.privateKeyPassword = privateKeyPassword.text;
        } else {
            values.identity = username.text;
            values.password = password.text;
        }
        if (tunneled) {
            values.domain = domain.text;
            if (!noCaRequired.checked) {
                values.caCert = caCert.path;
                values.caCertPassword = caCertPassword.text;
            }
        }
        if (eap === "peap" || eap === "ttls" || eap === "fast")
            values.anonymousIdentity = anonymousIdentity.text;

        if (network.hidden === true)
            values.hidden = true;

        if (eap === "peap") {
            values.peapVersion = peapVersion.current.value;
            values.phase2Auth = peapInner.current.value;
        } else if (eap === "ttls") {
            values[ttlsInner.current.eap ? "phase2AuthEap" : "phase2Auth"] = ttlsInner.current.value;
        } else if (eap === "fast") {
            values.phase2Auth = fastInner.current.value;
            values.pacFile = pacFile.path;
            values.fastProvisioning = pacProvisioning.checked ? fastProvisioning.current.value : "0";
        }
        return values;
    }

    function connect() {
        if (missing !== "" || connecting)
            return ;

        error = "";
        WifiProfiles.connect(request(), (ok, error) => {
            page.error = error;
            if (ok && page.editing)
                page.back();
            else if (ok)
                page.stack.backTo("wifi");

        });
    }

    pageName: "enterprise"
    spacing: Metrics.spacing.large

    PageHeader {
        Layout.fillWidth: true
        title: page.network !== null ? page.network.name : ""
        toggleVisible: false
        onBackRequested: page.back()
    }

    // Scrolls past 470px, the control center being 680px tall.
    ControlBlock {
        Layout.fillWidth: true
        implicitHeight: Math.min(form.implicitHeight, 470) + 24

        // Into the block's padding by 6px a side, so the fields' bounce isn't cut.
        Flickable {
            anchors.fill: parent
            anchors.leftMargin: Metrics.spacing.normal
            anchors.rightMargin: Metrics.spacing.normal
            anchors.topMargin: Metrics.spacing.large
            anchors.bottomMargin: Metrics.spacing.large
            contentHeight: form.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: form

                x: 6
                width: parent.width - 12
                spacing: Metrics.spacing.normal
                enabled: !page.connecting && !page.loading

                FormSelect {
                    Layout.fillWidth: true
                    label: "Wi-Fi security"
                    options: page.securityOptions
                }

                FormSelect {
                    id: authSelect

                    Layout.fillWidth: true
                    visible: !page.leapSecurity
                    label: "Authentication"
                    options: page.methods
                }

                // TLS
                FormField {
                    id: identity

                    Layout.fillWidth: true
                    visible: page.eap === "tls"
                    label: "Identity"
                }

                FormField {
                    id: anonymousIdentity

                    Layout.fillWidth: true
                    visible: page.eap === "peap" || page.eap === "ttls" || page.eap === "fast"
                    label: "Anonymous identity"
                }

                FormFile {
                    id: pacFile

                    Layout.fillWidth: true
                    visible: page.eap === "fast"
                    label: "PAC file"
                    dialogTitle: "Choose a PAC file"
                    filters: [{
                        "name": "PAC files",
                        "globs": ["*.pac"]
                    }]
                }

                FormCheck {
                    id: pacProvisioning

                    visible: page.eap === "fast"
                    label: "Allow automatic PAC provisioning"
                    checked: true
                }

                FormSelect {
                    id: fastProvisioning

                    Layout.fillWidth: true
                    visible: page.eap === "fast"
                    enabled: pacProvisioning.checked
                    label: "PAC provisioning"
                    options: [{
                        "label": "Anonymous",
                        "value": "1"
                    }, {
                        "label": "Authenticated",
                        "value": "2"
                    }, {
                        "label": "Both",
                        "value": "3"
                    }]
                }

                FormField {
                    id: domain

                    Layout.fillWidth: true
                    visible: page.tunneled
                    label: "Domain"
                    tooltip: "Suffix of the server certificate name."
                }

                FormFile {
                    id: caCert

                    Layout.fillWidth: true
                    visible: page.tunneled
                    enabled: !noCaRequired.checked
                    label: "CA certificate"
                    dialogTitle: "Choose a CA Certificate"
                    filters: [page.caFilter]
                }

                FormField {
                    id: caCertPassword

                    Layout.fillWidth: true
                    visible: page.tunneled && caCert.path !== "" && !noCaRequired.checked
                    label: "CA certificate password"
                    secret: true
                }

                FormCheck {
                    id: noCaRequired

                    visible: page.tunneled
                    label: "No CA certificate is required"
                }

                FormFile {
                    id: userCert

                    Layout.fillWidth: true
                    visible: page.eap === "tls"
                    label: "User certificate"
                    dialogTitle: "Choose a User Certificate"
                    filters: [page.caFilter]
                }

                FormField {
                    id: userCertPassword

                    Layout.fillWidth: true
                    visible: page.eap === "tls" && userCert.path !== ""
                    label: "User certificate password"
                    secret: true
                }

                // A PKCS#12 certificate holds its key: the key fields are optional then.
                FormFile {
                    id: privateKey

                    Layout.fillWidth: true
                    visible: page.eap === "tls"
                    label: "User private key"
                    dialogTitle: "Choose a key for User Certificate"
                    filters: [{
                        "name": "DER, PEM, or PKCS#12 private keys",
                        "globs": ["*.der", "*.pem", "*.p12", "*.key"]
                    }]
                }

                FormField {
                    id: privateKeyPassword

                    Layout.fillWidth: true
                    visible: page.eap === "tls" && (privateKey.path !== "" || page.userCertIsPkcs12)
                    label: "User key password"
                    secret: true
                }

                FormSelect {
                    id: peapVersion

                    Layout.fillWidth: true
                    visible: page.eap === "peap"
                    label: "PEAP version"
                    options: [{
                        "label": "Automatic",
                        "value": ""
                    }, {
                        "label": "Version 0",
                        "value": "0"
                    }, {
                        "label": "Version 1",
                        "value": "1"
                    }]
                }

                FormSelect {
                    id: peapInner

                    Layout.fillWidth: true
                    visible: page.eap === "peap"
                    label: "Inner authentication"
                    options: [{
                        "label": "MSCHAPv2",
                        "value": "mschapv2"
                    }, {
                        "label": "MD5",
                        "value": "md5"
                    }, {
                        "label": "GTC",
                        "value": "gtc"
                    }]
                }

                // The EAP ones go in phase2-autheap, the others in phase2-auth.
                FormSelect {
                    id: ttlsInner

                    Layout.fillWidth: true
                    visible: page.eap === "ttls"
                    label: "Inner authentication"
                    options: [{
                        "label": "PAP",
                        "value": "pap"
                    }, {
                        "label": "MSCHAP",
                        "value": "mschap"
                    }, {
                        "label": "MSCHAPv2",
                        "value": "mschapv2",
                        "eap": true
                    }, {
                        "label": "MSCHAPv2 (no EAP)",
                        "value": "mschapv2"
                    }, {
                        "label": "CHAP",
                        "value": "chap"
                    }, {
                        "label": "MD5",
                        "value": "md5",
                        "eap": true
                    }, {
                        "label": "GTC",
                        "value": "gtc",
                        "eap": true
                    }]
                }

                FormSelect {
                    id: fastInner

                    Layout.fillWidth: true
                    visible: page.eap === "fast"
                    label: "Inner authentication"
                    options: [{
                        "label": "GTC",
                        "value": "gtc"
                    }, {
                        "label": "MSCHAPv2",
                        "value": "mschapv2"
                    }]
                }

                FormField {
                    id: username

                    Layout.fillWidth: true
                    visible: page.userPass
                    label: "Username"
                    onAccepted: password.input.forceActiveFocus()
                }

                FormField {
                    id: password

                    Layout.fillWidth: true
                    visible: page.userPass
                    label: "Password"
                    secret: true
                    revealed: showPassword.checked
                    onAccepted: page.connect()
                }

                FormCheck {
                    id: showPassword

                    visible: page.userPass
                    label: "Show password"
                }

            }

        }

    }

    Text {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.WordWrap
        text: page.error
        textFormat: Text.PlainText
        color: Colors.red
        font.family: Metrics.font
        font.pixelSize: Metrics.text.body
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Metrics.spacing.normal

        Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.loading ? "Loading the saved settings…" : page.connecting ? "Connecting…" : page.missing !== "" ? page.missing.charAt(0).toUpperCase() + page.missing.slice(1) : ""
            textFormat: Text.PlainText
            color: Colors.secondary
            font.family: Metrics.font
            font.pixelSize: Metrics.text.body
        }

        ConnectButton {
            label: page.editing ? "Save" : "Connect"
            busy: page.connecting
            available: page.missing === "" && !page.connecting && !page.loading
            onClicked: page.connect()
        }

    }

}
