//! Opt-in check for VRRemote. Never runs against a user's saved profile.
use hbb_common::{
    anyhow::{ensure, Context},
    base64::{engine::general_purpose::STANDARD, Engine as _},
    config::{Config, PeerConfig},
    protobuf::Message,
    rendezvous_proto::{rendezvous_message::Union, RegisterPeer, RendezvousMessage, RequestRelay},
    socket_client::connect_tcp,
    tokio,
    uuid::Uuid,
    ResultType,
};
use librustdesk::common;
use std::{env, fs, process::Command, time::Duration};

fn main() -> ResultType<()> {
    if env::var_os("VRREMOTE_TEST_PROFILE").is_none() {
        let tmp = env::temp_dir().join(format!("vrremote-{}", Uuid::new_v4()));
        fs::create_dir(&tmp)?;
        let status = Command::new(env::current_exe()?)
            .env("HOME", &tmp)
            .env("VRREMOTE_TEST_PROFILE", &tmp)
            .status();
        fs::remove_dir_all(tmp)?;
        ensure!(status?.success(), "VRRemote VPS test failed");
        return Ok(());
    }

    assert_eq!(env::var_os("HOME"), env::var_os("VRREMOTE_TEST_PROFILE"));
    assert!(common::global_init());
    common::load_custom_client();
    assert_eq!(common::get_app_name(), "VRRemote");
    assert!(Config::file().starts_with(env::var_os("HOME").context("Missing temporary HOME")?));
    assert!(Config::file().ends_with("VRRemote.toml"));
    assert_eq!(PeerConfig::default().view_style, "adaptive");
    assert_eq!(Config::get_rendezvous_server(), "103.245.236.153:21116");
    assert_eq!(Config::get_option("relay-server"), "103.245.236.153:21117");
    assert_eq!(Config::get_option("api-server"), "");
    assert_eq!(STANDARD.decode(Config::get_option("key"))?.len(), 32);
    println!(
        "Fresh VRRemote profile and server defaults OK, WebRTC = {}",
        common::get_webrtc_enabled()
    );

    common::test_nat_type();
    for _ in 0..120 {
        if Config::get_nat_type() != 0 {
            break;
        }
        std::thread::sleep(Duration::from_millis(100));
    }
    assert_ne!(
        Config::get_nat_type(),
        0,
        "No response to the two-port NAT test"
    );
    println!("ID server TCP NAT test OK");
    tokio::runtime::Builder::new_current_thread()
        .enable_all()
        .build()?
        .block_on(async {
            tokio::time::timeout(Duration::from_secs(20), check_services())
                .await
                .context("VPS check timed out")?
        })
}

async fn check_services() -> ResultType<()> {
    // First step only. No device key is registered and no real desktop ID is contacted.
    let mut hello = RendezvousMessage::new();
    hello.set_register_peer(RegisterPeer {
        id: Uuid::new_v4().simple().to_string(),
        serial: Config::get_serial(),
        ..Default::default()
    });
    let udp = tokio::net::UdpSocket::bind("0.0.0.0:0").await?;
    udp.connect(Config::get_rendezvous_server()).await?;
    let mut data = [0; 2048];
    let mut answered = false;
    for _ in 0..3 {
        udp.send(&hello.write_to_bytes()?).await?;
        if let Ok(result) = tokio::time::timeout(Duration::from_secs(2), udp.recv(&mut data)).await
        {
            let n = result?;
            let reply = RendezvousMessage::parse_from_bytes(&data[..n])?;
            if matches!(reply.union, Some(Union::RegisterPeerResponse(ref msg)) if msg.request_pk) {
                answered = true;
                break;
            }
        }
    }
    assert!(
        answered,
        "No public key request from the ID server over UDP"
    );
    println!("ID server UDP registration challenge OK");

    // Both ends of this temporary relay pair belong to this test. Only test bytes cross it.
    let relay = Config::get_option("relay-server");
    let mut pair = RendezvousMessage::new();
    pair.set_request_relay(RequestRelay {
        licence_key: Config::get_option("key"),
        uuid: Uuid::new_v4().to_string(),
        ..Default::default()
    });
    let mut a = connect_tcp(relay.as_str(), 5000).await?;
    a.send(&pair).await?;
    let mut b = connect_tcp(relay.as_str(), 5000).await?;
    b.send(&pair).await?;
    tokio::time::sleep(Duration::from_millis(250)).await;
    a.send_raw(b"VRRemote ping".to_vec()).await?;
    assert_eq!(
        &b.next()
            .await
            .context("Relay closed the test connection")??[..],
        b"VRRemote ping"
    );
    b.send_raw(b"VRRemote pong".to_vec()).await?;
    assert_eq!(
        &a.next()
            .await
            .context("Relay closed the test connection")??[..],
        b"VRRemote pong"
    );
    println!("Bidirectional relay test with the embedded key OK");
    Ok(())
}
