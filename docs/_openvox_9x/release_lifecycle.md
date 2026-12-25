---
layout: default
title: "OpenVox release lifecycle"
---

OpenVox has one current major version at a time. When a new major version ships, the previous one moves to maintenance for a limited time and then reaches end of life. A major version covers `openvox-agent`, `openvox-server`, and `openvoxdb`, which share its number.

## Major versions

| Major version | Status | End of life |
| ------------- | ------ | ----------- |
| [9.x](/openvox/9.x/release_notes.html) | Current | Not scheduled |
| [8.x](/openvox/8.x/release_notes.html) | Maintenance | Not yet announced |
| 7.x | End of life | Final release 7.37.2, June 6, 2025 |

- **Current:** receives new functionality, bug fixes, and security fixes.
- **Maintenance:** receives high-priority and security fixes only.
- **End of life:** receives no further releases.

OpenVox 8 receives fixes until at least April 2, 2027, six months after the 9.0.0 release. The project has not set its end-of-life date yet, and [community-triage#110](https://github.com/voxpupuli/community-triage/issues/110) tracks the decision. To move to the current major version, see [Upgrading from OpenVox 8 to OpenVox 9](/openvox/9.x/upgrade_major.html).

For related details, see:

- [Agent and server version compatibility](system_requirements.html#agent-and-server-version-compatibility) for which agent versions each server accepts.
- [Component versions in recent releases](component_versions.html) for the versions in each release.
- [About openvox-agent](about_agent.html) and [OpenVox repositories and packages](openvox_platform.html) for what the packages contain.
- [System requirements](system_requirements.html#openvox-agent-and-operating-system-support-life-cycles) and [Supported platforms](supported_platforms.html) for operating system support, which is separate from a major version's status.
