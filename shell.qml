import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    // ------------------------------------------------------------------
    // Design tokens
    // ------------------------------------------------------------------
    property string bgObsidian: "#0f1115"
    property string bgSurface: "#F00F1115"
    property string borderGlass: "#14FFFFFF"
    property string textPrimary: "#e5e7eb"
    property string textSecondary: "#8b929c"
    property string fontFamily: "Space Grotesk"
    
    // GitHub Theme (Dynamic)
    property string accentName: "Teal"
    property string rampEmpty: "#1a1d29"
    property string rampL1: "#134e4a"
    property string rampL2: "#0f766e"
    property string rampL3: "#14b8a6"
    property string rampL4: "#5eead4"
    property string accentColor: "#5eead4"

    // LeetCode Theme (Strictly #FB8924)
    readonly property string lcAccent: "#FB8924"

    // --- State ---
    property var days: []
    property var weekTotals: []
    property var lcDays: []
    property var lcWeekTotals: []
    property var ghLanguages: []
    property var lcLanguages: []
    
    property int streak: 0
    property int total: 0
    property string login: ""
    property string usernameInput: ""
    
    property int lcStreak: 0
    property int lcTotal: 0
    property string lcLogin: ""
    property string lcUsernameInput: ""
    
    property string status: ""
    property bool positionLocked: false
    property bool settingsOpen: false
    property bool customizeOpen: false
    
    property int positionTop: 64
    property int positionRight: 64
    property int widgetWidth: 380
    property int widgetHeight: 540
    
    property real menuX: 0
    property real menuY: 0

    property string settingsPath: Quickshell.env("HOME") + "/.config/quickshell/github-hive-orbit/settings.json"
    property bool isFetching: false
    property bool lcIsFetching: false
    property string errorMessage: ""
    property string lcError: ""

    Component.onCompleted: root.loadSettings()

    // ------------------------------------------------------------------
    // Data Fetching (GitHub via public APIs)
    // ------------------------------------------------------------------
    Process {
        id: fetchGhCal
        command: ["curl", "-s", "https://github-contributions-api.jogruber.de/v4/" + root.usernameInput.trim() + "?y=last"]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseGhCal(this.text) }
    }

    Process {
        id: fetchGhRepos
        command: ["curl", "-s", "https://api.github.com/users/" + root.usernameInput.trim() + "/repos?per_page=100"]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseGhRepos(this.text) }
    }

    // ------------------------------------------------------------------
    // Data Fetching (LeetCode)
    // ------------------------------------------------------------------
    Process {
        id: fetchLc
        command: ["curl", "-s", "-X", "POST", "https://leetcode.com/graphql", 
                  "-H", "Content-Type: application/json", 
                  "-H", "User-Agent: Mozilla/5.0", 
                  "-d", "{\"query\":\"query userProfileCalendar($username: String!) { matchedUser(username: $username) { userCalendar { streak submissionCalendar } languageProblemCount { languageName problemsSolved } } }\",\"variables\":{\"username\":\"" + root.lcUsernameInput + "\"}}"]
        running: false
        stdout: StdioCollector { onStreamFinished: root.parseLc(this.text) }
    }

    Process {
        id: settingsRead
        command: ["sh", "-c", "cat " + root.settingsPath]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                var text = this.text.trim();
                if (text.length === 0) return;
                var data;
                try { data = JSON.parse(text); } catch (e) { return; }
                root.applySettings(data);
            }
        }
    }

    Process {
        id: settingsWrite
        command: ["sh", "-c", ""]
        running: false
    }

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------
    function getLcLangColor(name) {
        var map = {
            "C++": "#f34b7d", "Java": "#b07219", "Python": "#3572A5", 
            "Python3": "#3572A5", "C": "#555555", "C#": "#178600", 
            "JavaScript": "#f1e05a", "TypeScript": "#3178c6", "Ruby": "#701516", 
            "Go": "#00ADD8", "Rust": "#dea584", "Swift": "#ffac45", 
            "Kotlin": "#A97BFF", "PHP": "#4F5D95", "SQL": "#e38c00"
        };
        return map[name] || root.lcAccent;
    }

    function setGhAccent(name) {
        accentName = name;
        if (name === "Teal") {
            accentColor = "#5eead4";
            rampL1 = "#134e4a"; rampL2 = "#0f766e"; rampL3 = "#14b8a6"; rampL4 = "#5eead4";
        } else if (name === "Violet") {
            accentColor = "#8b5cf6";
            rampL1 = "#4c1d95"; rampL2 = "#6d28d9"; rampL3 = "#8b5cf6"; rampL4 = "#c084fc";
        } else if (name === "Neon Pink") {
            accentColor = "#d946ef";
            rampL1 = "#701a75"; rampL2 = "#a21caf"; rampL3 = "#d946ef"; rampL4 = "#f0abfc";
        } else if (name === "Cyan") {
            accentColor = "#22d3ee";
            rampL1 = "#164e63"; rampL2 = "#0e7490"; rampL3 = "#06b6d4"; rampL4 = "#22d3ee";
        } else if (name === "Rose") {
            accentColor = "#fb7185";
            rampL1 = "#881337"; rampL2 = "#be123c"; rampL3 = "#f43f5e"; rampL4 = "#fb7185";
        } else if (name === "Orange") {
            accentColor = "#f97316";
            rampL1 = "#7c2d12"; rampL2 = "#c2410c"; rampL3 = "#f97316"; rampL4 = "#fdba74";
        }
        root.saveSettings();
    }

    function moveBy(dx, dy) {
        if (positionLocked) return;
        positionRight = Math.max(0, Math.min(2400, positionRight - dx));
        positionTop = Math.max(0, Math.min(1800, positionTop + dy));
    }

    function setSize(w) {
        widgetWidth = Math.max(340, Math.min(480, w));
        widgetHeight = Math.max(500, Math.round(widgetWidth * 1.42));
        root.saveSettings();
    }

    // ------------------------------------------------------------------
    // Fetch & Parse
    // ------------------------------------------------------------------
    function fetchStats() {
        if (root.isFetching) return;
        if (root.usernameInput.trim() === "") return;
        root.isFetching = true;
        root.errorMessage = "";
        root.status = "Fetching GitHub…";
        fetchGhCal.running = false;
        fetchGhCal.running = true;
        fetchGhRepos.running = false;
        fetchGhRepos.running = true;
    }

    function fetchLcStats() {
        if (root.lcUsernameInput.trim() === "") return;
        if (root.lcIsFetching) return;
        root.lcIsFetching = true;
        root.lcError = "";
        fetchLc.running = false;
        fetchLc.running = true;
    }

    function parseGhCal(text) {
        var res;
        try { res = JSON.parse(text); } catch (e) { root.status = "GitHub Parse Error"; root.isFetching = false; return; }
        
        if (!res.contributions || res.contributions.length === 0) {
            root.status = "GitHub User Not Found"; 
            root.isFetching = false; 
            return;
        }

        var ds = [];
        var today = new Date();
        today.setHours(0, 0, 0, 0);
        
        var map = {};
        res.contributions.forEach(function(c) { map[c.date] = c.count; });
        
        for (var i = 364; i >= 0; i--) {
            var d = new Date(today.getTime());
            d.setDate(today.getDate() - i);
            var yyyy = d.getFullYear();
            var mm = String(d.getMonth() + 1).padStart(2, '0');
            var dd = String(d.getDate()).padStart(2, '0');
            var dateStr = yyyy + '-' + mm + '-' + dd;
            ds.push(map[dateStr] || 0);
        }
        
        var st = 0, i = ds.length - 1;
        if (i >= 0 && ds[i] === 0) i--;
        while (i >= 0 && ds[i] > 0) { st++; i--; }

        root.login = root.usernameInput;
        root.total = res.total.lastYear || 0;
        root.days = ds;
        root.streak = st;
        root.status = "Updated successfully";
        root.isFetching = false;
        
        var wt = [], s = 0;
        for (var i = 0; i < ds.length; i++) {
            s += ds[i];
            if ((i + 1) % 7 === 0) { wt.push(s); s = 0; }
        }
        if (ds.length % 7 !== 0) wt.push(s);
        root.weekTotals = wt.slice(-52);

        root.saveSettings();
    }

    function parseGhRepos(text) {
        var res;
        try { res = JSON.parse(text); } catch (e) { return; }
        if (!Array.isArray(res)) return;
        
        var langMap = {};
        var total = 0;
        res.forEach(function(repo) {
            if (repo.language) {
                langMap[repo.language] = (langMap[repo.language] || 0) + 1;
                total++;
            }
        });
        
        var ranked = [];
        for (var k in langMap) {
            ranked.push({ name: k, count: langMap[k] });
        }
        ranked.sort(function(a, b) { return b.count - a.count; });
        
        var langList = [];
        var fallbackColors = ["#fde047", "#fb923c", "#22d3ee", "#60a5fa"];
        for (var i = 0; i < Math.min(3, ranked.length); i++) {
            langList.push({
                name: ranked[i].name,
                percent: total > 0 ? Math.round(ranked[i].count / total * 1000) / 10 : 0,
                color: fallbackColors[i] || root.accentColor
            });
        }
        root.ghLanguages = langList;
    }

    function parseLc(text) {
        root.lcIsFetching = false;
        var res;
        try { res = JSON.parse(text); } catch (e) { root.lcError = "LeetCode Parse Error"; return; }
        if (!res.data || !res.data.matchedUser || !res.data.matchedUser.userCalendar) {
            root.lcError = "LeetCode User Not Found"; return;
        }
        var user = res.data.matchedUser;
        root.lcStreak = user.userCalendar.streak || 0;
        
        var subCal = {};
        try { subCal = JSON.parse(user.userCalendar.submissionCalendar); } catch (e) { subCal = {}; }

        var lcMap = {};
        for (var key in subCal) {
            var d = new Date(parseInt(key) * 1000);
            var yyyy = d.getFullYear();
            var mm = String(d.getMonth() + 1).padStart(2, '0');
            var dd = String(d.getDate()).padStart(2, '0');
            var dateStr = yyyy + '-' + mm + '-' + dd;
            lcMap[dateStr] = subCal[key];
        }

        var ds = [];
        var today = new Date();
        today.setHours(0, 0, 0, 0);
        for (var i = 364; i >= 0; i--) {
            var d = new Date(today.getTime());
            d.setDate(today.getDate() - i);
            var yyyy = d.getFullYear();
            var mm = String(d.getMonth() + 1).padStart(2, '0');
            var dd = String(d.getDate()).padStart(2, '0');
            var dateStr = yyyy + '-' + mm + '-' + dd;
            ds.push(lcMap[dateStr] || 0);
        }
        
        var wt = [], s = 0;
        for (var i = 0; i < ds.length; i++) {
            s += ds[i];
            if ((i + 1) % 7 === 0) { wt.push(s); s = 0; }
        }
        if (ds.length % 7 !== 0) wt.push(s);

        var lcLangs = [];
        if (user.languageProblemCount) {
            var langArr = user.languageProblemCount;
            var totalSolved = 0;
            langArr.forEach(function(l) { totalSolved += l.problemsSolved; });
            langArr.sort(function(a, b) { return b.problemsSolved - a.problemsSolved; });
            
            for (var i = 0; i < Math.min(3, langArr.length); i++) {
                lcLangs.push({
                    name: langArr[i].languageName,
                    percent: totalSolved > 0 ? Math.round(langArr[i].problemsSolved / totalSolved * 1000) / 10 : 0,
                    color: getLcLangColor(langArr[i].languageName)
                });
            }
        }

        root.lcLogin = root.lcUsernameInput;
        root.lcDays = ds;
        root.lcWeekTotals = wt.slice(-52);
        root.lcTotal = ds.reduce(function(a, b) { return a + b; }, 0);
        root.lcLanguages = lcLangs;
        root.lcError = "";
        root.saveSettings();
    }

    function loadSettings() {
        settingsRead.running = false;
        settingsRead.running = true;
    }

    function applySettings(data) {
        if (typeof data.positionTop === "number") root.positionTop = data.positionTop;
        if (typeof data.positionRight === "number") root.positionRight = data.positionRight;
        if (typeof data.widgetWidth === "number") root.widgetWidth = data.widgetWidth;
        if (typeof data.accentName === "string") root.setGhAccent(data.accentName);
        if (typeof data.lcUsernameInput === "string" && data.lcUsernameInput !== "") {
            root.lcUsernameInput = data.lcUsernameInput;
            root.fetchLcStats();
        }
        if (typeof data.usernameInput === "string") {
            root.usernameInput = data.usernameInput;
            root.fetchStats();
        }
    }

    function saveSettings() {
        var s = root;
        var cmd = "mkdir -p \"$(dirname \"" + s.settingsPath + "\")\" && jq -n ";
        cmd += "--argjson positionTop " + s.positionTop + " ";
        cmd += "--argjson positionRight " + s.positionRight + " ";
        cmd += "--argjson widgetWidth " + s.widgetWidth + " ";
        cmd += "--arg usernameInput \"" + s.usernameInput + "\" ";
        cmd += "--arg lcUsernameInput \"" + s.lcUsernameInput + "\" ";
        cmd += "--arg accentName \"" + s.accentName + "\" ";
        cmd += "'{positionTop:$positionTop,positionRight:$positionRight,widgetWidth:$widgetWidth,usernameInput:$usernameInput,lcUsernameInput:$lcUsernameInput,accentName:$accentName}' > \"" + s.settingsPath + "\"";
        settingsWrite.command = ["sh", "-c", cmd];
        settingsWrite.running = false;
        settingsWrite.running = true;
    }

    // ------------------------------------------------------------------
    // Window (Duplicated on all screens)
    // ------------------------------------------------------------------
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            property var modelData
            screen: modelData // Binds each window to a specific monitor

            WlrLayershell.layer: WlrLayer.Bottom 
            WlrLayershell.namespace: "gh-hive-orbit"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; right: true }
            margins { top: root.positionTop; right: root.positionRight }
            implicitWidth: root.widgetWidth
            implicitHeight: root.widgetHeight
            color: "transparent"

            Rectangle {
                id: card
                anchors.fill: parent
                radius: 24
                color: root.bgSurface
                border.color: root.borderGlass
                border.width: 1
                clip: true

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 46
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#1AFFFFFF" }
                        GradientStop { position: 1.0; color: "#00FFFFFF" }
                    }
                    radius: 24
                }

                // HEADER
                ColumnLayout {
                    id: headerCol
                    anchors.top: parent.top
                    anchors.topMargin: 22
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    spacing: 12

                    // GitHub Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { 
                            text: "GitHub:"; 
                            color: root.textSecondary; 
                            font.pixelSize: 12; 
                            font.family: root.fontFamily; 
                            Layout.preferredWidth: 65 
                        }
                        
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 20
                            
                            Text {
                                text: "Enter GitHub username"
                                color: "#4b5563"
                                font.pixelSize: 12
                                font.family: root.fontFamily
                                visible: ghInput.text === ""
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            
                            TextInput {
                                id: ghInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.usernameInput
                                color: root.textPrimary
                                font.pixelSize: 12
                                font.family: root.fontFamily
                                activeFocusOnPress: true
                                selectByMouse: true
                                onTextChanged: root.usernameInput = text
                                onAccepted: { root.fetchStats(); focus = false; }
                            }
                            
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                height: 1
                                color: ghInput.activeFocus ? root.accentColor : "#2A2A30"
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 18; Layout.preferredHeight: 18
                            radius: 9; color: ghRefreshArea.pressed ? "#1FFFFFFF" : "transparent"
                            Text { anchors.centerIn: parent; text: root.isFetching ? "⏳" : "↻"; color: root.accentColor; font.pixelSize: 14 }
                            MouseArea { id: ghRefreshArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.fetchStats(); }
                        }
                        Text { text: root.streak + "d"; color: root.accentColor; font.pixelSize: 12; font.family: root.fontFamily; font.bold: true; Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight }
                    }

                    // LeetCode Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { 
                            text: "LeetCode:"; 
                            color: root.textSecondary; 
                            font.pixelSize: 12; 
                            font.family: root.fontFamily; 
                            Layout.preferredWidth: 65 
                        }
                        
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 20
                            
                            Text {
                                text: "Enter LeetCode username"
                                color: "#4b5563"
                                font.pixelSize: 12
                                font.family: root.fontFamily
                                visible: lcInput.text === ""
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            
                            TextInput {
                                id: lcInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.lcUsernameInput
                                color: root.textPrimary
                                font.pixelSize: 12
                                font.family: root.fontFamily
                                activeFocusOnPress: true
                                selectByMouse: true
                                onTextChanged: root.lcUsernameInput = text
                                onAccepted: { root.fetchLcStats(); focus = false; }
                            }
                            
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                height: 1
                                color: lcInput.activeFocus ? root.lcAccent : "#2A2A30"
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 18; Layout.preferredHeight: 18
                            radius: 9; color: lcRefreshArea.pressed ? "#1FFFFFFF" : "transparent"
                            Text { anchors.centerIn: parent; text: root.lcIsFetching ? "⏳" : "↻"; color: root.lcAccent; font.pixelSize: 14 }
                            MouseArea { id: lcRefreshArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.fetchLcStats(); }
                        }
                        Text { text: root.lcStreak + "d"; color: root.lcAccent; font.pixelSize: 12; font.family: root.fontFamily; font.bold: true; Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight }
                    }
                }

                // UNIFIED HEATMAP
                Canvas {
                    id: cv
                    anchors.top: headerCol.bottom
                    anchors.topMargin: 16
                    anchors.bottom: statsRow.top
                    anchors.bottomMargin: 16
                    anchors.left: parent.left
                    anchors.right: parent.right

                    Connections {
                        target: root
                        function onDaysChanged() { cv.requestPaint(); }
                        function onLcDaysChanged() { cv.requestPaint(); }
                        function onWeekTotalsChanged() { cv.requestPaint(); }
                        function onLcWeekTotalsChanged() { cv.requestPaint(); }
                    }

                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()

                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        var cx = width / 2, cy = height / 2;
                        var u = Math.min(width, height) / 280;

                        // Orbit
                        var maxWeeks = Math.max(root.weekTotals.length, root.lcWeekTotals.length);
                        var combinedWeeks = [];
                        var wm = 1;
                        for (var i = 0; i < maxWeeks; i++) {
                            var ghW = root.weekTotals[root.weekTotals.length - maxWeeks + i] || 0;
                            var lcW = root.lcWeekTotals[root.lcWeekTotals.length - maxWeeks + i] || 0;
                            var sum = ghW + lcW;
                            combinedWeeks.push(sum);
                            wm = Math.max(wm, sum);
                        }

                        var tickCount = Math.min(combinedWeeks.length, 52);
                        var innerR = 76 * u, minLen = 6 * u, maxLen = 34 * u;
                        ctx.lineCap = "round"; ctx.lineWidth = 3.2 * u;
                        for (var t = 0; t < tickCount; t++) {
                            var ang = (t / tickCount) * 2 * Math.PI - Math.PI / 2;
                            var v = combinedWeeks[t] / wm;
                            var tl = v === 0 ? 0 : Math.min(4, Math.ceil(v * 4));
                            var len = minLen + Math.pow(v, 0.7) * (maxLen - minLen);
                            ctx.strokeStyle = [root.rampEmpty, root.rampL1, root.rampL2, root.rampL3, root.rampL4][tl];
                            ctx.beginPath();
                            ctx.moveTo(cx + Math.cos(ang) * innerR, cy + Math.sin(ang) * innerR);
                            ctx.lineTo(cx + Math.cos(ang) * (innerR + len), cy + Math.sin(ang) * (innerR + len));
                            ctx.stroke();
                        }

                        // Hive
                        var cell = 8.4 * u, s3 = Math.sqrt(3);
                        var dirs = [[1, 0], [1, -1], [0, -1], [-1, 0], [-1, 1], [0, 1]];
                        var cells = [[0, 0]];
                        for (var ring = 1; ring <= 4; ring++) {
                            var q = -ring, r = ring;
                            for (var d = 0; d < 6; d++) {
                                for (var step = 0; step < ring; step++) {
                                    cells.push([q, r]); q += dirs[d][0]; r += dirs[d][1];
                                }
                            }
                        }

                        var nGh = root.days.length;
                        var nLc = root.lcDays.length;

                        var mx = 1;
                        for (var j = 0; j < cells.length; j++) {
                            var ghIdx = nGh - 1 - j;
                            var lcIdx = nLc - 1 - j;
                            var ghCnt = (ghIdx >= 0 && ghIdx < nGh) ? root.days[ghIdx] : 0;
                            var lcCnt = (lcIdx >= 0 && lcIdx < nLc) ? root.lcDays[lcIdx] : 0;
                            mx = Math.max(mx, ghCnt + lcCnt);
                        }

                        ctx.lineJoin = "round"; var hr = cell - 1.9 * u;
                        
                        for (var j = 0; j < cells.length; j++) {
                            var ghIdx = nGh - 1 - j;
                            var lcIdx = nLc - 1 - j;
                            var ghCnt = (ghIdx >= 0 && ghIdx < nGh) ? root.days[ghIdx] : 0;
                            var lcCnt = (lcIdx >= 0 && lcIdx < nLc) ? root.lcDays[lcIdx] : 0;
                            
                            var totalCnt = ghCnt + lcCnt;
                            var lv = totalCnt === 0 ? 0 : Math.min(4, Math.ceil(totalCnt / mx * 4));
                            
                            var x = cx + cell * s3 * (cells[j][0] + cells[j][1] / 2);
                            var y = cy + cell * 1.5 * cells[j][1];

                            var ghColor = [root.rampEmpty, root.rampL1, root.rampL2, root.rampL3, root.rampL4][lv];
                            var lcColor = root.lcAccent;

                            if (ghCnt > 0 && lcCnt > 0) {
                                // SPLIT
                                ctx.beginPath();
                                ctx.moveTo(x, y - hr); ctx.lineTo(x - (hr * s3/2), y - (hr/2));
                                ctx.lineTo(x - (hr * s3/2), y + (hr/2)); ctx.lineTo(x, y + hr);
                                ctx.closePath();
                                ctx.fillStyle = ghColor; ctx.strokeStyle = ghColor;
                                ctx.lineWidth = 1.6 * u; ctx.fill(); ctx.stroke();

                                ctx.beginPath();
                                ctx.moveTo(x, y - hr); ctx.lineTo(x + (hr * s3/2), y - (hr/2));
                                ctx.lineTo(x + (hr * s3/2), y + (hr/2)); ctx.lineTo(x, y + hr);
                                ctx.closePath();
                                ctx.fillStyle = lcColor; ctx.strokeStyle = lcColor;
                                ctx.fill(); ctx.stroke();

                                ctx.beginPath(); ctx.moveTo(x, y - hr); ctx.lineTo(x, y + hr);
                                ctx.strokeStyle = root.bgObsidian; ctx.lineWidth = 1.5 * u; ctx.stroke();
                                
                            } else if (lcCnt > 0) {
                                ctx.beginPath();
                                for (var m = 0; m < 6; m++) {
                                    var a = Math.PI / 180 * (60 * m - 30);
                                    var px = x + hr * Math.cos(a), py = y + hr * Math.sin(a);
                                    if (m === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                                }
                                ctx.closePath();
                                ctx.fillStyle = lcColor; ctx.strokeStyle = lcColor;
                                ctx.lineWidth = 1.6 * u; ctx.fill(); ctx.stroke();
                            } else {
                                ctx.beginPath();
                                for (var m = 0; m < 6; m++) {
                                    var a = Math.PI / 180 * (60 * m - 30);
                                    var px = x + hr * Math.cos(a), py = y + hr * Math.sin(a);
                                    if (m === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                                }
                                ctx.closePath();
                                ctx.fillStyle = ghColor; ctx.strokeStyle = ghColor;
                                ctx.lineWidth = 1.6 * u; ctx.fill(); ctx.stroke();
                            }

                            if (j === 0) {
                                ctx.beginPath();
                                for (var m = 0; m < 6; m++) {
                                    var a = Math.PI / 180 * (60 * m - 30);
                                    var px = x + hr * Math.cos(a), py = y + hr * Math.sin(a);
                                    if (m === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                                }
                                ctx.closePath();
                                ctx.strokeStyle = "rgba(255,255,255,0.9)";
                                ctx.lineWidth = 1.5 * u; ctx.stroke();
                            }
                        }
                    }
                }

                // STATS SECTION
                RowLayout {
                    id: statsRow
                    anchors.bottom: footerText.top
                    anchors.bottomMargin: 12
                    anchors.left: parent.left
                    anchors.leftMargin: 20
                    anchors.right: parent.right
                    anchors.rightMargin: 20
                    height: 100
                    spacing: 14

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8
                        
                        Text { text: "GITHUB"; color: root.accentColor; font.pixelSize: 9; font.family: root.fontFamily; font.bold: true }
                        Repeater {
                            model: root.ghLanguages
                            delegate: Item {
                                Layout.fillWidth: true
                                height: 18
                                Text { text: modelData.name; color: root.textPrimary; font.pixelSize: 10; font.family: root.fontFamily; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; width: parent.width - 35 }
                                Text { text: modelData.percent.toFixed(1) + "%"; color: modelData.color; font.pixelSize: 10; font.family: root.fontFamily; font.bold: true; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
                                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; radius: 1; color: "#1a1d29" }
                                Rectangle { anchors.bottom: parent.bottom; width: parent.width * (modelData.percent / 100); height: 2; radius: 1; color: modelData.color }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    Rectangle { Layout.fillHeight: true; width: 1; color: root.borderGlass }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8
                        
                        Text { text: "LEETCODE"; color: root.lcAccent; font.pixelSize: 9; font.family: root.fontFamily; font.bold: true }
                        Repeater {
                            model: root.lcLanguages
                            delegate: Item {
                                Layout.fillWidth: true
                                height: 18
                                Text { text: modelData.name; color: root.textPrimary; font.pixelSize: 10; font.family: root.fontFamily; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; width: parent.width - 35 }
                                Text { text: modelData.percent.toFixed(1) + "%"; color: modelData.color; font.pixelSize: 10; font.family: root.fontFamily; font.bold: true; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
                                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; radius: 1; color: "#1a1d29" }
                                Rectangle { anchors.bottom: parent.bottom; width: parent.width * (modelData.percent / 100); height: 2; radius: 1; color: modelData.color }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                // FOOTER
                Text {
                    id: footerText
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 18
                    elide: Text.ElideRight
                    color: root.errorMessage.length || root.lcError.length ? "#f47272" : root.textSecondary
                    font.pixelSize: 10
                    font.family: root.fontFamily
                    text: {
                        if (root.errorMessage) return root.errorMessage;
                        if (root.lcError) return root.lcError;
                        var parts = [];
                        if (root.total > 0) parts.push(root.total + " GitHub");
                        if (root.lcTotal > 0) parts.push(root.lcTotal + " LC");
                        if (parts.length === 0) return root.status;
                        return parts.join("  ·  ");
                    }
                }

                // DRAG AREA
                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    z: -1 
                    enabled: !root.positionLocked && !root.settingsOpen && !ghInput.activeFocus && !lcInput.activeFocus
                    acceptedButtons: Qt.LeftButton
                    hoverEnabled: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : (containsMouse ? Qt.OpenHandCursor : Qt.ArrowCursor)
                    property point previousGlobalPosition: Qt.point(0, 0)

                    onPressed: function(mouse) { previousGlobalPosition = mapToGlobal(Qt.point(mouse.x, mouse.y)); }
                    onPositionChanged: function(mouse) {
                        if (!(mouse.buttons & Qt.LeftButton)) return;
                        var currentGlobalPosition = mapToGlobal(Qt.point(mouse.x, mouse.y));
                        var dx = currentGlobalPosition.x - previousGlobalPosition.x;
                        var dy = currentGlobalPosition.y - previousGlobalPosition.y;
                        if (dx !== 0 || dy !== 0) root.moveBy(dx, dy);
                        previousGlobalPosition = currentGlobalPosition;
                    }
                }

                // RIGHT CLICK LISTENER
                MouseArea {
                    anchors.fill: parent
                    z: 10
                    acceptedButtons: Qt.RightButton
                    onClicked: function(mouse) {
                        root.menuX = mouse.x;
                        root.menuY = mouse.y;
                        root.settingsOpen = !root.settingsOpen;
                        root.customizeOpen = false;
                    }
                }

                // CLOSE MENU ON OUTSIDE CLICK
                MouseArea {
                    anchors.fill: parent
                    z: 900
                    visible: root.settingsOpen
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.settingsOpen = false
                }

                // PREMIUM CONTEXT MENU
                Rectangle {
                    id: menu
                    z: 950
                    width: 230
                    height: menuCol.implicitHeight + 24
                    radius: 12
                    color: "#141416"
                    border.color: "#2A2A30"
                    border.width: 1
                    visible: root.settingsOpen
                    x: Math.max(10, Math.min(win.width - width - 10, root.menuX))
                    y: Math.max(10, Math.min(win.height - height - 10, root.menuY))

                    ColumnLayout {
                        id: menuCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text {
                                text: "HIVE ORBIT"
                                color: "#E0E0E0"
                                font.pixelSize: 10
                                font.family: root.fontFamily
                                font.bold: true
                                font.letterSpacing: 1.2
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: "#2A2A30"
                            }
                        }
                        
                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 6
                            color: "#1A1A1E"
                            border.color: "#2A2A30"
                            border.width: 1
                            
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Size"
                                color: "#E0E0E0"
                                font.pixelSize: 11
                                font.family: root.fontFamily
                            }
                            
                            RowLayout {
                                anchors.right: parent.right; anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                
                                Rectangle {
                                    width: 24; height: 24; radius: 4
                                    color: minusMa.containsMouse ? "#2A2A30" : "transparent"
                                    Text { anchors.centerIn: parent; text: "−"; color: "#E0E0E0"; font.pixelSize: 14 }
                                    MouseArea { id: minusMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.setSize(root.widgetWidth - 20); }
                                }
                                Text {
                                    text: Math.round(root.widgetWidth / 380 * 100) + "%"
                                    color: "#E0E0E0"
                                    font.pixelSize: 10
                                    font.family: root.fontFamily
                                    Layout.preferredWidth: 36
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                Rectangle {
                                    width: 24; height: 24; radius: 4
                                    color: plusMa.containsMouse ? "#2A2A30" : "transparent"
                                    Text { anchors.centerIn: parent; text: "+"; color: "#E0E0E0"; font.pixelSize: 14 }
                                    MouseArea { id: plusMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.setSize(root.widgetWidth + 20); }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 6
                            color: resetMa.containsMouse ? "#2A2A30" : "#1A1A1E"
                            border.color: "#2A2A30"
                            border.width: 1
                            
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "⛶  Reset size"
                                color: "#E0E0E0"
                                font.pixelSize: 11
                                font.family: root.fontFamily
                            }
                            MouseArea { id: resetMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.setSize(380); }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 6
                            color: root.positionLocked ? "#FFFFFF" : (lockMa.containsMouse ? "#2A2A30" : "#1A1A1E")
                            border.color: root.positionLocked ? "#FFFFFF" : "#2A2A30"
                            border.width: 1
                            
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Lock"
                                color: root.positionLocked ? "#000000" : "#E0E0E0"
                                font.pixelSize: 11
                                font.bold: root.positionLocked
                                font.family: root.fontFamily
                            }
                            Text {
                                anchors.right: parent.right; anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.positionLocked ? "On" : "Off"
                                color: root.positionLocked ? "#000000" : "#888888"
                                font.pixelSize: 11
                                font.family: root.fontFamily
                            }
                            MouseArea {
                                id: lockMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: { root.positionLocked = !root.positionLocked; root.saveSettings(); }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 6
                            color: root.customizeOpen ? "#FFFFFF" : (customizeMa.containsMouse ? "#2A2A30" : "#1A1A1E")
                            border.color: root.customizeOpen ? "#FFFFFF" : "#2A2A30"
                            border.width: 1
                            
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "⚙  Customize..."
                                color: root.customizeOpen ? "#000000" : "#E0E0E0"
                                font.pixelSize: 11
                                font.bold: root.customizeOpen
                                font.family: root.fontFamily
                            }
                            MouseArea {
                                id: customizeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.customizeOpen = !root.customizeOpen
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: root.customizeOpen
                            spacing: 8
                            
                            Rectangle { Layout.fillWidth: true; height: 1; color: "#2A2A30" }
                            
                            Text {
                                text: "GITHUB ACCENT"
                                color: "#888888"
                                font.pixelSize: 9
                                font.family: root.fontFamily
                                font.bold: true
                            }
                            
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                
                                Repeater {
                                    model: [
                                        { name: "Teal", color: "#5eead4" },
                                        { name: "Violet", color: "#8b5cf6" },
                                        { name: "Neon Pink", color: "#d946ef" },
                                        { name: "Cyan", color: "#22d3ee" },
                                        { name: "Rose", color: "#fb7185" },
                                        { name: "Orange", color: "#f97316" }
                                    ]
                                    delegate: Rectangle {
                                        width: 20; height: 20; radius: 10
                                        color: modelData.color
                                        border.color: root.accentName === modelData.name ? "#FFFFFF" : "transparent"
                                        border.width: root.accentName === modelData.name ? 2 : 0
                                        
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: {
                                                root.setGhAccent(modelData.name);
                                            }
                                        }
                                    }
                                }
                            }
                            
                            Rectangle { Layout.fillWidth: true; height: 1; color: "#2A2A30" }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 6
                            color: refreshMa.containsMouse ? "#2A2A30" : "#1A1A1E"
                            border.color: "#2A2A30"
                            border.width: 1
                            
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "↻  Refresh now"
                                color: "#E0E0E0"
                                font.pixelSize: 11
                                font.family: root.fontFamily
                            }
                            MouseArea {
                                id: refreshMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: { 
                                    root.fetchStats(); 
                                    root.fetchLcStats(); 
                                    root.settingsOpen = false; 
                                }
                            }
                        }
                        
                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 6
                            color: reloadMa.containsMouse ? "#2A2A30" : "#1A1A1E"
                            border.color: "#2A2A30"
                            border.width: 1
                            
                            Text {
                                anchors.left: parent.left; anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Reload shell"
                                color: "#E0E0E0"
                                font.pixelSize: 11
                                font.family: root.fontFamily
                            }
                            MouseArea { 
                                id: reloadMa
                                anchors.fill: parent; 
                                hoverEnabled: true
                                onClicked: {
                                    root.settingsOpen = false;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
