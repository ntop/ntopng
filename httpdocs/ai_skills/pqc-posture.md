---
name: pqc-posture
description: Post-quantum cryptography (PQC) posture of the TLS, QUIC, SSH and IPsec key exchanges, from the flows or from the hourly assets. Load it for PQC, post-quantum, quantum-safe, harvest-now-decrypt-later or key exchange group questions.
version: 3
---

# Post-quantum posture

Outcome: how much of the encrypted traffic, and which hosts, still use a classical key exchange.

The state of a key exchange is `PQC_STATE`, a number. Name it in the report, never show the number alone:
- 0 unknown, 2 not analysed: the key exchange was not read. Leave them out of every share and give their count apart.
- 1 cleartext: no encryption at all.
- 3 classical (client side only), 4 classical (server side only), 5 classical: not post-quantum, readable later by a quantum computer.
- 6 client offers post-quantum, server unknown.
- 7 hybrid (classical plus post-quantum, for example X25519MLKEM768), 8 post-quantum only: both are safe.
- 9 handshake not seen: the start of the connection was missed, so the state is not known.
Not post-quantum are 1, 3, 4 and 5. Post-quantum are 7 and 8. `PQC_STATE` is filled only on the Enterprise XXL edition: when every row is 0, say so and stop.

Two sources, with different shapes:
1. `flows`: one row per connection. Use `PQC_STATE`, `NEGOTIATED_GROUP` (for example X25519MLKEM768, or an SSH method such as mlkem768x25519-sha256), `L7_TRANSPORT_VERSION` (TLSv1.3, QUIC, SSHv2, IKEv2) and the protocol in `L7_PROTO`. Get the protocol ids with `resolve_proto` for TLS, QUIC, SSH and IPSec, never a guessed number.
2. `hourly_pqc_assets`: one row per local host, role (0 client, 1 server), protocol, group and state, summed per hour, so it is the inventory of the local hosts. `NUM_FLOWS`, `BYTES_SENT` and `BYTES_RCVD` are sums. Distinct peers and server names are aggregate columns: read them with `uniqMerge(PEERS)` and `groupUniqArrayMerge(SNIS)`. The last minutes are missing, because it is aggregated per hour.

Steps:
1. `describe_table` for the table. Load flow-sql-rules.
2. Count the connections (or assets) by state. Shares use only the states that were read (not 0 and 2).
3. Group by protocol and by negotiated group, with the number of connections and the share of each.
4. Find who is not post-quantum: the local hosts that are the client or the server of the classical connections, with the number of connections, the peers and the protocol. Look at local hosts first, the remote ones are not in the control of the operator.
5. Look at the exposed servers: local servers with a classical group that receive connections from other networks.

Always list every state of the table, also the ones with 0 connections (shown as 0), so the reader sees the whole picture.

When the user asks where to find or see the PQC state in the GUI, also load `ntopng-navigation` and answer with the link of the page (the asset page with its PQC Status tab for one host, the PQC Posture dashboard for the whole network), then add the numbers.

`hourly_pqc_assets` has no protocol name: join `l7_protocols AS l7 ON l7.PROTO_ID = hourly_pqc_assets.L7_PROTO` to get `l7.PROTO_NAME`, never write `l7.PROTO_NAME` without the join.
