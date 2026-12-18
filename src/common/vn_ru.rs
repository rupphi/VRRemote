//! Network defaults for the VN–RU desktop build. The private key stays on the VPS.
use base::config::keys;
use hbb_common::config::{Config, APP_NAME, DEFAULT_SETTINGS};

const HOST: &str = "103.245.236.153";
const RELAY: &str = "103.245.236.153:21117";
const PUBLIC_KEY: &str = "3ONU3tkBa9jUp5993hcxaSR2ngV7J4MmebIvxbcQ0vQ=";

fn defaults_for(host: &str) -> Option<[(&'static str, &'static str); 3]> {
    // Don't mix another saved server with our relay or key.
    if !host.is_empty() && host != HOST && host != format!("{HOST}:21116") {
        return None;
    }
    Some([
        (keys::OPTION_CUSTOM_RENDEZVOUS_SERVER, HOST),
        (keys::OPTION_RELAY_SERVER, RELAY),
        (keys::OPTION_KEY, PUBLIC_KEY),
    ])
}

pub(super) fn apply() {
    // Select the VRRemote profile before the first read of persisted network settings.
    *APP_NAME.write().unwrap_or_else(|e| e.into_inner()) = "VRRemote".to_owned();
    let host = Config::get_option(keys::OPTION_CUSTOM_RENDEZVOUS_SERVER);
    if let Some(pairs) = defaults_for(&host) {
        let mut options = DEFAULT_SETTINGS.write().unwrap_or_else(|e| e.into_inner());
        for (key, value) in pairs {
            options
                .entry(key.to_owned())
                .or_insert_with(|| value.to_owned());
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn vn_ru_network_defaults() {
        let settings = defaults_for("").expect("new profile");
        assert_eq!(settings[0], ("custom-rendezvous-server", "103.245.236.153"));
        assert_eq!(settings[1], ("relay-server", "103.245.236.153:21117"));
        assert_eq!(settings[2].0, "key");
        assert_eq!(settings[2].1.len(), 44);
        assert_eq!(defaults_for("103.245.236.153:21116"), Some(settings));
        assert!(defaults_for("other.example").is_none());
    }
}
