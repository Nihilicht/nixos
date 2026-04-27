import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

Window {
  id: root
  visibility: Window.FullScreen
  flags: Qt.FramelessWindowHint
  visible: true
  color: "#1e1e2e"

  // State to track if the sidebar is open or closed
  property bool showSidebar: true

  // Current time property updated by the Timer
  property var now: new Date()

  property string session: ""
  property string feedbackText: ""
  property bool isError: false

  // The Decoder: Translates raw Linux outputs into elegant UI text
  function decodeMessage(rawMsg) {
    console.log(`1: ${rawMsg}`);
    let msg = rawMsg.toLowerCase();
  
    // Authentication Failures
    if (msg.includes("incorrect") || msg.includes("failure") || msg.includes("denied") || msg.endsWith("auth_err")) {
      return "Unrecognized credentials. The threshold remains closed.";
    }
    // Timeouts
    if (msg.includes("timeout")) {
      return "The invocation timed out.";
    }
    // Biometrics/System Prompts (if you ever add them)
    if (msg.includes("finger") || msg.includes("fprint")) {
      return "Awaiting biometric signature...";
    }
  
    // Fallback: Return original but strip standard PAM prefixes
    // return rawMsg.replace(/pam_.*?: /g, "").trim();
    return `Raw: ${rawMsg}`;
  }


  Process {
    id: userFileReader
    command: ["cat", "/etc/greetd/users.conf"] // Absolute path recommended for greeters
    stdout: StdioCollector {
      onStreamFinished: {
        var text = this.text.trim();
        if (text.length > 0) {
          userModel.clear();
          var lines = text.split('\n');
      
          for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line.includes("=") && !line.startsWith("#")) {
              var parts = line.split('=');
              userModel.append({ 
                "name": parts[0].trim(), 
                "session": parts[1].trim() 
              });
            }
          }
        }
      }
    }
  }

  Process {
    id: shutdownProcess
    command: ["systemctl", "poweroff"]
  }
  
  Process {
    id: rebootProcess
    command: ["systemctl", "reboot"]
  }
  
  Component.onCompleted: {
    userFileReader.running = true;
    passwordInput.forceActiveFocus();
  }

  // Updates the time every 1000 milliseconds (1 second)
  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: root.now = new Date()
  }

  // 1. Base Wallpaper
  Image {
    id: wallpaper
    anchors.fill: parent
    source: "background.jpg"
    fillMode: Image.PreserveAspectCrop
  }

  // 2. System Clock & Date (Bottom Right)
  Column {
    anchors.bottom: parent.bottom
    anchors.right: parent.right
    anchors.margins: 50 // Keep it away from the absolute edges
    spacing: 0

    Text {
      // Formats as 12:30 AM/PM. Use "HH:mm" for 24-hour time.
      text: Qt.formatTime(root.now, "hh:mm AP")
      color: "#cdd6f4"
      font.pixelSize: 84
      font.bold: true
      anchors.right: parent.right
      
      // Outline helps visibility regardless of light/dark wallpaper
      style: Text.Outline 
      styleColor: "#11111b"
    }

    Text {
      // Formats as Monday, April 27
      text: Qt.formatDate(root.now, "dddd, MMMM d")
      color: "#a6adc8"
      font.pixelSize: 28
      anchors.right: parent.right
      
      style: Text.Outline
      styleColor: "#11111b"
    }
  }

  // 3. Click the background to close/open the sidebar
  MouseArea {
    anchors.fill: parent
    onClicked: root.showSidebar = !root.showSidebar
  }

  Connections {
    target: Greetd

    function onAuthMessage(message, error, responseRequired, echoResponse) {
      console.log(`2: ${message}, ${error}, ${responseRequired}, ${echoResponse}`);
      if(responseRequired) {
        Greetd.respond(passwordInput.text);
      } else {
        root.feedbackText = decodeMessage(message);
        root.isError = error;
      }
      feedbackTimer.restart();
    }

    function onAuthFailure(message) {
      console.log(`3: ${message}`);
      root.feedbackText = decodeMessage(message);
      root.isError = true;
      feedbackTimer.restart();
    }

    function onReadyToLaunch() {
      console.log(`4:N/A`);
      root.feedbackText = "";
      feedbackTimer.restart();
      Greetd.launch(["uwsm", "start", root.session]);
    }
  }

  // Timer to clear the error message automatically
  Timer {
    id: feedbackTimer
    interval: 6000 // Slightly longer to allow reading
    onTriggered: root.feedbackText = ""
  }

  // 4. Left Sidebar
  Item {
    id: sidebar
    width: 400
    height: parent.height
    // Slide out to the left (-width) when hidden
    x: root.showSidebar ? 0 : -width
    clip: true

    Behavior on x {
      NumberAnimation { duration: 400; easing.type: Easing.OutExpo }
    }

    // --- BACKDROP BLUR TRICK ---
    Item {
      width: root.width
      height: root.height
      x: -sidebar.x
      y: 0

      Image {
        id: blurredBg
        anchors.fill: parent
        source: "background.jpg"
        fillMode: Image.PreserveAspectCrop
        visible: false 
      }

      MultiEffect {
        source: blurredBg
        anchors.fill: blurredBg
        blurEnabled: true
        blurMax: 64
        blur: 1.0
      }
    }

    // Dark frosted-glass tint over the blur
    Rectangle {
      anchors.fill: parent
      color: Qt.rgba(0.12, 0.12, 0.17, 0.65)
    }

    // Click Blocker
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
    }

    // --- LOGIN CONTENT ---
    Column {
      anchors.centerIn: parent
      spacing: 20

      Text {
        text: "The Threshold"
        color: "#cdd6f4"
        font.pixelSize: 32
        font.letterSpacing: 2
        anchors.horizontalCenter: parent.horizontalCenter
      }

      Rectangle {
        width: 300
        height: 50
        color: "#313244"
        radius: 5
        anchors.horizontalCenter: parent.horizontalCenter

        // Stores the user data loaded from the JSON
        ListModel {
          id: userModel
        }

        ComboBox {
          id: userSelector
          anchors.fill: parent
          model: userModel
          textRole: "name" // Displays the "name" field from the JSON

          onCountChanged: {
            if (count > 0 && currentIndex === -1) {
              currentIndex = 0;
            }
          }

          onActivated: {
            passwordInput.forceActiveFocus();
            root.feedbackText = "";
          }

          // 1. Remove the default grey button background
          background: null 

          // 2. Style the selected text
          contentItem: Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 10
            text: userSelector.currentText
            color: "#cdd6f4"
            font.pixelSize: 20
            verticalAlignment: Text.AlignVCenter
          }

          // 3. Add a subtle dropdown arrow
          indicator: Button {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 15
            width: 20
            height: 20

            // Native Icon Engine: Automatically masks and colors your SVGs
            icon.source: userSelector.popup.visible ? "chevron-up.svg" : "chevron-down.svg"
            icon.color: userSelector.popup.visible ? "#cdd6f4" : "#6c7086"
            icon.width: width
            icon.height: height

            // Styling: Clean, no background or padding
            background: null
            padding: 0

            enabled: false
          }
          
          // 4. Style the dropdown menu (Popup)
          popup: Popup {
            y: userSelector.height + 5
            width: userSelector.width
            padding: 5
            
            background: Rectangle {
              color: "#1e1e2e" // Darker background for the list
              radius: 5
              border.color: "#313244"
            }

            contentItem: ListView {
              clip: true
              implicitHeight: contentHeight
              model: userSelector.popup.visible ? userSelector.delegateModel : null
            }
          }

          // 5. Style the individual list items inside the dropdown
          delegate: ItemDelegate {
            id: delegateItem
            width: userSelector.width - 10
            height: 40

            // Enable hover tracking for the list items
            hoverEnabled: true
            
            // Highlighting logic: active if mouse is over OR if item is selected via keyboard
            highlighted: userSelector.highlightedIndex === index
            
            contentItem: Text {
              text: model.name
              // Switches to dark text when background is light (hovered)
              color: (delegateItem.hovered || delegateItem.highlighted) ? "#11111b" : "#cdd6f4"
              font.pixelSize: 20
              verticalAlignment: Text.AlignVCenter
              leftPadding: 10
              
              Behavior on color { ColorAnimation { duration: 100 } }
            }
            
            background: Rectangle {
              radius: 3
              // Use Catppuccin Blue (#89b4fa) for the hover state
              color: (delegateItem.hovered || delegateItem.highlighted) ? "#89b4fa" : "transparent"
              
              Behavior on color { ColorAnimation { duration: 100 } }
            }
          }
        }
      }

      Rectangle {
        width: 300
        height: 50
        color: "#313244"
        radius: 5
        anchors.horizontalCenter: parent.horizontalCenter


        TextInput {
          id: passwordInput
          anchors.left: parent.left
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          anchors.right: showPasswordBtn.left // Stops text from going under the icon
          anchors.margins: 10
          echoMode: TextInput.Password
          color: "#cdd6f4"
          font.pixelSize: 20
          verticalAlignment: TextInput.AlignVCenter

          clip: true

          // Bonus: Pressing Enter while typing password will log you in
          onAccepted: {
            root.feedbackText = "";
            let selectedItem = userModel.get(userSelector.currentIndex)
            root.session = selectedItem.session;
            
            Greetd.createSession(selectedItem.name)
          }
          onTextChanged: root.feedbackText = ""
        }
        Button {
          id: showPasswordBtn
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.rightMargin: 15
          width: 20
          height: 24

          // The native Qt Icon engine automatically masks and recolors the SVG
          icon.source: pressed ? "eye-open.svg" : "eye-closed.svg"
          icon.color: pressed ? "#cdd6f4" : "#6c7086"
          icon.width: width
          icon.height: height

          // Strip away all default button borders, backgrounds, and margins
          background: null
          padding: 0

          // The Button natively tracks its own pressed state
          onPressed: passwordInput.echoMode = TextInput.Normal
          onReleased: passwordInput.echoMode = TextInput.Password
          onCanceled: passwordInput.echoMode = TextInput.Password

          // Add MouseArea strictly for the hand cursor. 
          // 'Qt.NoButton' ensures it doesn't steal clicks from the Button underneath.
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.NoButton 
          }
        }
      }

      // 4. The AWAKEN Button
      Rectangle {
        id: awakenButton
        width: 300; height: 50; radius: 5
        anchors.horizontalCenter: parent.horizontalCenter
    
        // Background & Hover
        color: awakenMouseArea.containsMouse ? Qt.lighter("#89b4fa", 1.05) : "#89b4fa"
        Behavior on color { ColorAnimation { duration: 150 } }

        // --- THE ELEGANT RIPPLE (CANVAS) ---
        Canvas {
          id: rippleCanvas
          anchors.fill: parent
      
          // Internal properties to animate
          property real rippleX: 0
          property real rippleY: 0
          property real rippleRadius: 0
          property real rippleOpacity: 0

          // Re-draw whenever a property changes
          onRippleRadiusChanged: requestPaint()
          onRippleOpacityChanged: requestPaint()

          onPaint: {
            var ctx = getContext("2d");
            ctx.reset();

            // 1. Define the rounded clipping path (The Button Shape)
            ctx.beginPath();
            ctx.roundedRect(0, 0, width, height, awakenButton.radius, awakenButton.radius);
            ctx.clip(); // Everything drawn after this is clipped to the button's radius

            // 2. Draw the Lavender Circle
            ctx.beginPath();
            ctx.fillStyle = Qt.rgba(180/255, 190/255, 254/255, rippleOpacity); // #b4befe
            ctx.arc(rippleX, rippleY, rippleRadius, 0, Math.PI * 2);
            ctx.fill();
          }
        }

        Text {
          anchors.centerIn: parent
          text: "AWAKEN"
          color: "#11111b"
          font.pixelSize: 18; font.bold: true; font.letterSpacing: 4
        }

        MouseArea {
          id: awakenMouseArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
      
          onPressed: (mouse) => {
            rippleCanvas.rippleX = mouse.x;
            rippleCanvas.rippleY = mouse.y;
            rippleAnim.restart();
          }

          onClicked: {
            root.feedbackText = "";
            let selectedUser = userModel.get(userSelector.currentIndex);
            Greetd.createSession(selectedUser.name);
            Greetd.respond(passwordInput.text);
            Greetd.launch(["uwsm", "start", selectedUser.session]);
          }
        }

        // Animation driving the Canvas properties
        ParallelAnimation {
          id: rippleAnim
          NumberAnimation { 
            target: rippleCanvas; property: "rippleRadius"; 
            from: 0; to: 350; duration: 500; easing.type: Easing.OutCubic 
          }
          NumberAnimation { 
            target: rippleCanvas; property: "rippleOpacity"; 
            from: 0.8; to: 0.0; duration: 500; easing.type: Easing.OutQuad 
          }
        }
      }
                       
      Rectangle {
        id: feedbackCard
        width: 300
        // Dynamically size height based on text, with a minimum of 40px
        height: Math.max(40, feedbackLabel.implicitHeight + 20)
        radius: 5
        anchors.horizontalCenter: parent.horizontalCenter
  
        // Darker background to contrast with the inputs
        color: "#181825" 
        // Colored border matching the state
        border.color: root.isError ? Qt.rgba(0.95, 0.54, 0.65, 0.5) : Qt.rgba(0.53, 0.7, 0.98, 0.5)
        border.width: 1

        // Fade in/out
        opacity: root.feedbackText !== "" ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutQuad } }

        Text {
          id: feedbackLabel
          anchors.centerIn: parent
          width: parent.width - 30 // Padding inside the card
          text: root.feedbackText
          color: root.isError ? "#f38ba8" : "#89b4fa"
          font.pixelSize: 14
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.WordWrap
        }

        // Shake the entire card, not just the text
        onOpacityChanged: {
          if (opacity === 1.0 && root.isError) {
            shakeAnim.start();
          }
        }

        SequentialAnimation on x {
          id: shakeAnim
          running: false
          // Starts from center, shakes left/right, returns to center
          NumberAnimation { from: feedbackCard.width/2 - 150; to: feedbackCard.width/2 - 140; duration: 40; easing.type: Easing.OutQuad }
          NumberAnimation { from: feedbackCard.width/2 - 140; to: feedbackCard.width/2 - 160; duration: 40; easing.type: Easing.InOutQuad }
          NumberAnimation { from: feedbackCard.width/2 - 160; to: feedbackCard.width/2 - 150; duration: 40; easing.type: Easing.InQuad }
        }
      }
    }


    Row {
      anchors.bottom: parent.bottom
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottomMargin: 30
      spacing: 30

      // Reboot Button
      Button {
        id: rebootBtn
        text: "Reboot"
        
        // Native Icon engine handles the SVG
        icon.source: "reboot.svg"
        icon.color: "#a6adc8"
        icon.width: 18
        icon.height: 18

        // Remove the grey button box
        background: null
        padding: 0
        spacing: 8 // Space between the SVG and the Text

        // Customize the text color natively
        palette.buttonText: icon.color
        font.pixelSize: 16

        // Action
        onClicked: rebootProcess.running = true

        // Hand Cursor setup
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.NoButton 
        }
        // --- THE UNDERLINE ---
        Rectangle {
          anchors.bottom: parent.bottom
          anchors.bottomMargin: -4 // Gives the text a little breathing room
          // anchors.horizontalCenter: parent.horizontalCenter
          
          // Expands to full width on hover, shrinks to 0 when mouse leaves
          width: parent.hovered ? parent.width : 0 
          height: 2

          radius: 2
          
          // Dynamically matches whatever color the icon uses
          color: parent.icon.color 

          // Smoothly animate the expansion/contraction
          Behavior on width {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
          }
        }
      }
      
      // Shutdown Button
      Button {
        id: powerOffBtn
        text: "Power Off"

        // CRITICAL: Tells the button to track mouse hover events natively
        hoverEnabled: true 
        
        // Native Icon engine handles the SVG
        icon.source: "power-off.svg"
        icon.color: "#f38ba8" // Your red accent color
        icon.width: 18
        icon.height: 18

        // Remove the grey button box
        background: null
        padding: 0
        spacing: 8 // Space between the SVG and the Text

        // Customize the text color natively
        palette.buttonText: icon.color
        font.pixelSize: 16

        // Action
        onClicked: shutdownProcess.running = true

        // Hand Cursor setup
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.NoButton 
        }

        // --- THE UNDERLINE ---
        Rectangle {
          anchors.bottom: parent.bottom
          anchors.bottomMargin: -4 // Gives the text a little breathing room
          // anchors.horizontalCenter: parent.horizontalCenter
          
          // Expands to full width on hover, shrinks to 0 when mouse leaves
          width: parent.hovered ? parent.width : 0 
          height: 2

          radius: 2
          
          // Dynamically matches whatever color the icon uses
          color: parent.icon.color 

          // Smoothly animate the expansion/contraction
          Behavior on width {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
          }
        }
      }
    }
  }
}
