# Data Model: US-060

The feature adds no persistent entities, tables, migrations or API payload fields. Its inputs are request transport at the trusted HTTPS boundary, matched route classification, explicit availability policy, response type and status, and built asset location. Its outputs are response headers.

The existing route groups and build output provide these inputs. The [response contract](contracts/response-headers.md) defines their observable effects.
