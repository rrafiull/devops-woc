# FileVault scan (${NAME} the fixes)

ZAP by [Checkmarx](https://checkmarx.com/).


## Summary of Alerts

| Risk Level | Number of Alerts |
| --- | --- |
| High | 0 |
| Medium | 1 |
| Low | 0 |
| Informational | 1 |




## Insights

| Level | Reason | Site | Description | Statistic |
| --- | --- | --- | --- | --- |
| Low | Warning |  | ZAP warnings logged - see the zap.log file for details | 7    |
| Info | Informational |  | Percentage of network failures | 1 % |
| Info | Informational | http://after:3000 | Percentage of responses with status code 2xx | 72 % |
| Info | Informational | http://after:3000 | Percentage of responses with status code 4xx | 27 % |
| Info | Informational | http://after:3000 | Percentage of endpoints with content type application/javascript | 16 % |
| Info | Informational | http://after:3000 | Percentage of endpoints with content type application/json | 16 % |
| Info | Informational | http://after:3000 | Percentage of endpoints with content type text/css | 16 % |
| Info | Informational | http://after:3000 | Percentage of endpoints with content type text/html | 50 % |
| Info | Informational | http://after:3000 | Percentage of endpoints with method GET | 100 % |
| Info | Informational | http://after:3000 | Count of total endpoints | 6    |







## Alerts

| Name | Risk Level | Number of Instances |
| --- | --- | --- |
| Sub Resource Integrity Attribute Missing | Medium | 2 |
| Modern Web Application | Informational | 1 |




## Alert Detail



### [ Sub Resource Integrity Attribute Missing ](https://www.zaproxy.org/docs/alerts/90003/)



##### Medium (High)

### Description

The integrity attribute is missing on a script or link tag served by an external server. The integrity tag prevents an attacker who have gained access to this server from injecting a malicious content.

* URL: http://after:3000
  * Node Name: `http://after:3000`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `<link href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;700&display=swap" rel="stylesheet">`
  * Other Info: ``
* URL: http://after:3000/
  * Node Name: `http://after:3000/`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `<link href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;700&display=swap" rel="stylesheet">`
  * Other Info: ``


Instances: 2

### Solution

Provide a valid integrity attribute to the tag.

### Reference


* [ https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Subresource_Integrity ](https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Subresource_Integrity)


#### CWE Id: [ 345 ](https://cwe.mitre.org/data/definitions/345.html)


#### WASC Id: 15

#### Source ID: 3

### [ Modern Web Application ](https://www.zaproxy.org/docs/alerts/10109/)



##### Informational (Medium)

### Description

The application appears to be a modern web application. If you need to explore it automatically then the Client Spider may well be more effective than the standard one.

* URL: http://after:3000
  * Node Name: `http://after:3000`
  * Method: `GET`
  * Parameter: ``
  * Attack: ``
  * Evidence: `<script src="app.js"></script>`
  * Other Info: `No links have been found while there are scripts, which is an indication that this is a modern web application.`


Instances: 1

### Solution

This is an informational alert and so no changes are required.

### Reference




#### Source ID: 3


