# DECISION ANSWER — issue 951 (OPEN)

## Question (issue title)
DECISION(wr261204-o-lan-plaintext): The spec (wr261204-o.2) makes a server on one player's machine or the LAN the default for 

## Operator response(s)

### 2026-12-05T15:33:11Z
I am concerned about an SSH tunnel being a security vulnerability, but I don't have the experience to determine whether it would be or not.  Do a proper security analysis of the SSH proposal and try to accurately determine whether or not this is a risk.

If the security analysis determines that allowing random clients to connect to a server through SSH is safe, then I am ok with accepting the recommended solution and keeping the SSH-tunnel route. But only if it is safe.

If it is not safe, we will have to find an alternative. What about encrypting and decrypting the messages before and after sending them over the WS connection as plaintext? That wouldn't require a WSS connection because we'd be handling the message encryption manually before sending it over the websocket. I don't think the websocket itself can tell if something has been pre-encrypted, so it should just handle it as plaintext. Is that correct or do we need another alternative?
