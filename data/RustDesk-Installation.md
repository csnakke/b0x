# RustDesk Installation

* Download the latest build from RustDesk - GitHub: https://github.com/rustdesk/rustdesk
* Make sure to enable the service as well
* Security Settings -> Set Enable Direct IP Access and add port `21118`
* Security Settings -> Set Permanent Password
* After that you can connect. In connections, check the option to Lock after session end and set OS Password
* Enable UFW to allow incoming connection: `sudo ufw allow proto tcp from 0.0.0.0/0 to any port 21118`
* Re-enable UFW as sudo ufw enable
