
package com.example.local_messenger_ddg

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.wifi.p2p.*
import android.os.Bundle
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.*
import java.net.ServerSocket
import java.net.Socket
import java.util.concurrent.Executors

class MainActivity: FlutterActivity() {
    private val TAG = "WifiDirectMain"
    private val METHOD_CHANNEL = "wifi_direct/methods"
    private val EVENT_CHANNEL = "wifi_direct/events"

    private var manager: WifiP2pManager? = null
    private var channelW: WifiP2pManager.Channel? = null
    private var receiver: BroadcastReceiver? = null
    private var intentFilter = IntentFilter()
    private var peers: MutableList<WifiP2pDevice> = mutableListOf()
    private var eventSink: EventChannel.EventSink? = null

    // Simple socket server/client
    private val executor = Executors.newCachedThreadPool()
    private var serverSocket: ServerSocket? = null
    private var socket: Socket? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        intentFilter.addAction(WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION)
        intentFilter.addAction(WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION)
        intentFilter.addAction(WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION)
        intentFilter.addAction(WifiP2pManager.WIFI_P2P_THIS_DEVICE_CHANGED_ACTION)

        manager = getSystemService(Context.WIFI_P2P_SERVICE) as WifiP2pManager
        channelW = manager?.initialize(this, mainLooper, null)
        receiver = WiFiDirectBroadcastReceiver(manager, channelW, this::onPeersAvailable, this::onConnectionInfo)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startDiscovery" -> {
                    if (checkPermissions()) {
                        startDiscovery()
                        result.success(true)
                    } else {
                        result.error("PERM", "Permissions not granted", null)
                    }
                }
                "stopDiscovery" -> {
                    stopDiscovery()
                    result.success(true)
                }
                "connect" -> {
                    val deviceAddress = call.argument<String>("deviceAddress")
                    deviceAddress?.let {
                        connectToPeer(it, result)
                    } ?: result.error("ARG", "deviceAddress required", null)
                }
                "startServer" -> {
                    startServer()
                    result.success(true)
                }
                "send" -> {
                    val msg = call.argument<String>("message") ?: ""
                    val ip = call.argument<String>("ip")
                    sendMessage(ip, msg)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(object: EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    override fun onResume() {
        super.onResume()
        registerReceiver(receiver, intentFilter)
    }

    override fun onPause() {
        super.onPause()
        try { unregisterReceiver(receiver) } catch (e: Exception) {}
    }

    private fun checkPermissions(): Boolean {
        val needed = arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        val missing = needed.any { ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED }
        if (missing) {
            ActivityCompat.requestPermissions(this, needed, 1001)
            return false
        }
        return true
    }

    private fun startDiscovery() {
        manager?.discoverPeers(channelW, object: WifiP2pManager.ActionListener {
            override fun onSuccess() {
                eventSink?.success(mapOf("event" to "discovery_started"))
            }
            override fun onFailure(reason: Int) {
                eventSink?.error("DISCOVERY_FAIL", "reason:$reason", null)
            }
        })
    }

    private fun stopDiscovery() {
        manager?.stopPeerDiscovery(channelW, object: WifiP2pManager.ActionListener{
            override fun onSuccess() { eventSink?.success(mapOf("event" to "discovery_stopped")) }
            override fun onFailure(reason: Int) { eventSink?.error("STOP_FAIL", "reason:$reason", null) }
        })
    }

    private fun onPeersAvailable(peerList: WifiP2pDeviceList) {
        peers.clear()
        peers.addAll(peerList.deviceList)
        val devices = peers.map { mapOf("deviceAddress" to it.deviceAddress, "deviceName" to it.deviceName, "status" to it.status) }
        eventSink?.success(mapOf("event" to "peers_changed", "peers" to devices))
    }

    private fun connectToPeer(deviceAddress: String, result: MethodChannel.Result) {
        val device = peers.find { it.deviceAddress == deviceAddress }
        if (device == null) {
            result.error("NOT_FOUND", "Device not found in last peers list", null)
            return
        }
        val config = WifiP2pConfig().apply { this.deviceAddress = device.deviceAddress; wps.setup = WpsInfo.PBC }
        manager?.connect(channelW, config, object: WifiP2pManager.ActionListener {
            override fun onSuccess() { result.success(true) }
            override fun onFailure(reason: Int) { result.error("CONNECT_FAIL", "reason:$reason", null) }
        })
    }

    private fun onConnectionInfo(info: WifiP2pInfo) {
        val isGroupOwner = info.isGroupOwner
        val groupFormed = info.groupFormed
        val hostAddr = info.groupOwnerAddress?.hostAddress
        eventSink?.success(mapOf("event" to "connection_info", "isGroupOwner" to isGroupOwner, "groupFormed" to groupFormed, "groupOwnerAddress" to hostAddr))
        // If group formed and I am group owner, start server; otherwise, can connect as client.
        if (groupFormed && isGroupOwner) {
            startServer()
        } else if (groupFormed && hostAddr != null) {
            // connect as client
            executor.execute { try { socket = Socket(hostAddr, 8988) ; listenSocket(socket) } catch (e: Exception) { Log.e(TAG, "Client connect fail", e) } }
        }
    }

    private fun startServer() {
        executor.execute {
            try {
                serverSocket = ServerSocket(8988)
                eventSink?.success(mapOf("event" to "server_started", "port" to 8988))
                val client = serverSocket!!.accept()
                socket = client
                listenSocket(client)
            } catch (e: Exception) {
                Log.e(TAG, "Server error", e)
                eventSink?.error("SERVER_ERR", e.message, null)
            }
        }
    }

    private fun listenSocket(s: Socket?) {
        try {
            val input = BufferedReader(InputStreamReader(s?.getInputStream()))
            var line: String?
            while (input.readLine().also { line = it } != null) {
                eventSink?.success(mapOf("event" to "message_received", "message" to line))
            }
        } catch (e: Exception) {
            Log.e(TAG, "Listen socket error", e)
        }
    }

    private fun sendMessage(ip: String?, message: String) {
        if (ip == null) {
            // if socket already exists, use it
            executor.execute {
                try {
                    val out = BufferedWriter(OutputStreamWriter(socket?.getOutputStream()))
                    out.write(message + "\n")
                    out.flush()
                    eventSink?.success(mapOf("event" to "message_sent", "message" to message))
                } catch (e: Exception) {
                    Log.e(TAG, "Send error", e)
                    eventSink?.error("SEND_ERR", e.message, null)
                }
            }
        } else {
            executor.execute {
                try {
                    val s = Socket(ip, 8988)
                    val out = BufferedWriter(OutputStreamWriter(s.getOutputStream()))
                    out.write(message + "\n")
                    out.flush()
                    s.close()
                    eventSink?.success(mapOf("event" to "message_sent", "message" to message))
                } catch (e: Exception) {
                    Log.e(TAG, "Send direct error", e)
                    eventSink?.error("SEND_DIRECT_ERR", e.message, null)
                }
            }
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try { serverSocket?.close() } catch (e: Exception) {}
        try { socket?.close() } catch (e: Exception) {}
        executor.shutdownNow()
    }
}

/**
 * BroadcastReceiver that forwards Wi-Fi P2P events back to MainActivity callbacks.
 */
class WiFiDirectBroadcastReceiver(
    private val manager: WifiP2pManager?,
    private val channel: WifiP2pManager.Channel?,
    private val peersCallback: (WifiP2pDeviceList) -> Unit,
    private val connectionCallback: (WifiP2pInfo) -> Unit
) : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: android.content.Intent?) {
        when (intent?.action) {
            WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION -> {
                val state = intent.getIntExtra(WifiP2pManager.EXTRA_WIFI_STATE, -1)
            }
            WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION -> {
                manager?.requestPeers(channel) { peers -> peersCallback(peers) }
            }
            WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION -> {
                val networkInfo = intent.getParcelableExtra<android.net.NetworkInfo>(WifiP2pManager.EXTRA_NETWORK_INFO)
                if (networkInfo?.isConnected == true) {
                    manager?.requestConnectionInfo(channel) { info -> connectionCallback(info) }
                }
            }
            WifiP2pManager.WIFI_P2P_THIS_DEVICE_CHANGED_ACTION -> {
                // device info changed
            }
        }
    }
}
