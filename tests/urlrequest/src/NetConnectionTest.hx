package;

import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.errors.ReferenceError;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.events.NetStatusEvent;
import openfl.net.NetConnection;
import openfl.net.URLRequestDefaults;
import openfl.net.NetStreamAppendBytesAction;
import openfl.net.NetStreamInfo;
import openfl.net.NetStreamPlayOptions;
import openfl.net.NetStreamPlayTransitions;
import openfl.net.ObjectEncoding;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class NetConnectionTest extends Test
{
	// Older versions of Haxe leave out the reading of a property whose value nobody takes
	private static function read(value:Dynamic):Void {}

	private function errorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	public function test_new_()
	{
		var connection = new NetConnection();
		Assert.isFalse(connection.connected);
		Assert.equals(connection, connection.client);
		Assert.equals(ObjectEncoding.AMF3, connection.objectEncoding);
		Assert.equals("none", connection.proxyType);
		Assert.isNull(connection.uri);
		Assert.equals(2126, errorID(function() read(connection.protocol)));
		Assert.equals(2126, errorID(function() read(connection.connectedProxyType)));
		Assert.equals(2126, errorID(function() read(connection.usingTLS)));
		Assert.raises(function() read(connection.protocol), ArgumentError);
	}

	#if (!flash || air)
	public function test_httpIdleTimeout()
	{
		var idleTimeout = URLRequestDefaults.idleTimeout;
		URLRequestDefaults.idleTimeout = 1234;
		var connection = new NetConnection();
		URLRequestDefaults.idleTimeout = idleTimeout;
		Assert.equals(0.0, connection.httpIdleTimeout);
		for (value in [5000, 0, 1.5])
		{
			connection.httpIdleTimeout = value;
			Assert.equals(value, connection.httpIdleTimeout);
		}
		Assert.equals(2006, errorID(function() connection.httpIdleTimeout = -1));
		try
		{
			connection.httpIdleTimeout = -1;
		}
		catch (e:RangeError)
		{
			Assert.equals("Error #2006: The supplied index is out of bounds.", e.message);
		}
		Assert.equals(1.5, connection.httpIdleTimeout);
	}
	#end

	public function test_connect()
	{
		var connection = new NetConnection();
		var events:Array<String> = [];
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(event:NetStatusEvent)
		{
			events.push(event.info.code + " " + event.info.level + " " + connection.connected);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
		});

		connection.connect(null);
		Assert.equals("NetConnection.Connect.Success status true", events.join(","));
		Assert.isTrue(connection.connected);
		Assert.equals("null", connection.uri);
		Assert.equals("rtmp", connection.protocol);
		Assert.equals("none", connection.connectedProxyType);
		Assert.isFalse(connection.usingTLS);

		events = [];
		connection.connect(null);
		Assert.equals("NetConnection.Connect.Closed status false,NetConnection.Connect.Success status true", events.join(","));
		Assert.isTrue(connection.connected);

		events = [];
		connection.close();
		Assert.equals("NetConnection.Connect.Closed status false", events.join(","));
		Assert.isFalse(connection.connected);
		Assert.isNull(connection.uri);
		Assert.equals(2126, errorID(function() read(connection.protocol)));

		events = [];
		connection.close();
		Assert.equals(0, events.length);
	}

	public function test_connect_empty()
	{
		var connection = new NetConnection();
		Assert.equals(2004, errorID(function() connection.connect("")));
		Assert.raises(function() connection.connect(""), ArgumentError);
		for (uri in ["http:", "https:", "rtmp:", "rtmpt:", " HTTP:", " RTMP: "])
		{
			Assert.equals(2004, errorID(function() connection.connect(uri)), uri);
		}
		Assert.isFalse(connection.connected);
		Assert.isNull(connection.uri);

		// these are addresses, though of nothing
		for (uri in ["http: ", "https: ", "http :", "rtmp :", "rtmpx:", " ", ":", "a", "https:/"])
		{
			Assert.equals(0, errorID(function() connection.connect(uri)), uri);
			Assert.equals(uri, connection.uri);
			Assert.isFalse(connection.connected);
		}
	}

	public function test_connect_in_handler()
	{
		var connection = new NetConnection();
		var ids:Array<Int> = [];
		var codes:Array<String> = [];
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(event:NetStatusEvent)
		{
			codes.push(event.info.code.split(".").pop());
			#if !flash
			// OpenFL has always let null connect here, so a handler that does it each time never ends
			if (codes.length == 1)
			#end
			ids.push(errorID(function() connection.connect(null)));
			ids.push(errorID(function() connection.connect("")));
			ids.push(errorID(function() connection.connect("http://localhost/")));
		});
		connection.connect(null);
		#if flash
		Assert.equals("2132,2004,2132", ids.join(","));
		Assert.equals("Success", codes.join(","));
		#else
		// The two events of the second connection come first
		Assert.equals("2004,2132,2004,2132,0,2004,2132", ids.join(","));
		Assert.equals("Success,Closed,Success", codes.join(","));
		#end
		Assert.isTrue(connection.connected);
		Assert.equals("null", connection.uri);

		ids = [];
		codes = [];
		#if !flash
		codes.push("no connection in the handler");
		#end
		connection.connect(null);
		Assert.equals(#if flash "2132,2004,2132,2132,2004,2132" #else "2004,2132,2004,2132" #end, ids.join(","));
		Assert.equals("Closed,Success", codes.slice(codes.length - 2).join(","));
	}

	public function test_client()
	{
		var connection = new NetConnection();
		var client = {};
		connection.client = client;
		Assert.equals(client, connection.client);

		var values:Array<Dynamic> = [null, 5, true, "a"];
		for (value in values)
		{
			Assert.equals(2004, errorID(function() connection.client = value), Std.string(value));
			Assert.raises(function() connection.client = value, TypeError);
		}
		Assert.equals(client, connection.client);
	}

	public function test_objectEncoding()
	{
		var connection = new NetConnection();
		connection.objectEncoding = ObjectEncoding.AMF0;
		Assert.equals(ObjectEncoding.AMF0, connection.objectEncoding);
		connection.objectEncoding = ObjectEncoding.AMF3;
		Assert.equals(ObjectEncoding.AMF3, connection.objectEncoding);

		var invalid:Int = 5;
		Assert.equals(2008, errorID(function() connection.objectEncoding = cast invalid));
		Assert.raises(function() connection.objectEncoding = cast invalid, ArgumentError);

		connection.connect(null);
		Assert.equals(1074, errorID(function() connection.objectEncoding = ObjectEncoding.AMF0));
		Assert.raises(function() connection.objectEncoding = ObjectEncoding.AMF0, ReferenceError);
		Assert.equals(ObjectEncoding.AMF3, connection.objectEncoding);
	}

	public function test_defaultObjectEncoding()
	{
		Assert.equals(ObjectEncoding.AMF3, NetConnection.defaultObjectEncoding);
		NetConnection.defaultObjectEncoding = ObjectEncoding.AMF0;
		var connection = new NetConnection();
		NetConnection.defaultObjectEncoding = ObjectEncoding.AMF3;
		Assert.equals(ObjectEncoding.AMF0, connection.objectEncoding);
	}

	public function test_proxyType()
	{
		var connection = new NetConnection();
		for (value in ["HTTP", "best", "x", ""])
		{
			connection.proxyType = value;
			Assert.equals(value, connection.proxyType);
		}
		Assert.equals(2007, errorID(function() connection.proxyType = null));
		Assert.raises(function() connection.proxyType = null, TypeError);
		Assert.equals("", connection.proxyType);
	}

	public function test_NetStreamAppendBytesAction()
	{
		Assert.equals("endSequence", (NetStreamAppendBytesAction.END_SEQUENCE : String));
		Assert.equals("resetBegin", (NetStreamAppendBytesAction.RESET_BEGIN : String));
		Assert.equals("resetSeek", (NetStreamAppendBytesAction.RESET_SEEK : String));
	}

	public function test_NetStreamPlayTransitions()
	{
		Assert.equals("append", (NetStreamPlayTransitions.APPEND : String));
		Assert.equals("appendAndWait", (NetStreamPlayTransitions.APPEND_AND_WAIT : String));
		Assert.equals("reset", (NetStreamPlayTransitions.RESET : String));
		Assert.equals("resume", (NetStreamPlayTransitions.RESUME : String));
		Assert.equals("stop", (NetStreamPlayTransitions.STOP : String));
		Assert.equals("swap", (NetStreamPlayTransitions.SWAP : String));
		Assert.equals("switch", (NetStreamPlayTransitions.SWITCH : String));
	}

	public function test_NetStreamPlayOptions()
	{
		var options = new NetStreamPlayOptions();
		Assert.equals(-1.0, options.len);
		Assert.equals(-1.0, options.offset);
		Assert.equals(-2.0, options.start);
		Assert.isNull(options.oldStreamName);
		Assert.isNull(options.streamName);
		Assert.isNull(options.transition);
		Assert.isTrue((options is EventDispatcher));

		options.transition = NetStreamPlayTransitions.SWITCH;
		Assert.equals("switch", options.transition);
	}

	public function test_NetStreamInfo()
	{
		var metaData = {};
		var xmpData = {};
		var info = new NetStreamInfo(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, metaData, xmpData, "u", "r", false);
		Assert.equals(1.0, info.currentBytesPerSecond);
		Assert.equals(2.0, info.byteCount);
		Assert.equals(3.0, info.maxBytesPerSecond);
		Assert.equals(4.0, info.audioBytesPerSecond);
		Assert.equals(5.0, info.audioByteCount);
		Assert.equals(6.0, info.videoBytesPerSecond);
		Assert.equals(7.0, info.videoByteCount);
		Assert.equals(8.0, info.dataBytesPerSecond);
		Assert.equals(9.0, info.dataByteCount);
		Assert.equals(10.0, info.playbackBytesPerSecond);
		Assert.equals(11.0, info.droppedFrames);
		Assert.equals(12.0, info.audioBufferByteLength);
		Assert.equals(13.0, info.videoBufferByteLength);
		Assert.equals(14.0, info.dataBufferByteLength);
		Assert.equals(15.0, info.audioBufferLength);
		Assert.equals(16.0, info.videoBufferLength);
		Assert.equals(17.0, info.dataBufferLength);
		Assert.equals(18.0, info.SRTT);
		Assert.equals(19.0, info.audioLossRate);
		Assert.equals(20.0, info.videoLossRate);
		Assert.equals(metaData, info.metaData);
		Assert.equals(xmpData, info.xmpData);
		Assert.equals("u", info.uri);
		Assert.equals("r", info.resourceName);
		Assert.isFalse(info.isLive);
	}

	public function test_NetStreamInfo_toString()
	{
		var info = new NetStreamInfo(1.5, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 1e21);
		Assert.isNull(info.metaData);
		Assert.isNull(info.xmpData);
		Assert.isNull(info.uri);
		Assert.isNull(info.resourceName);
		Assert.isTrue(info.isLive);
		Assert.equals("currentBytesPerSecond=1.5 byteCount=2 maxBytesPerSecond=3 audioBytesPerSecond=4 audioByteCount=5 videoBytesPerSecond=6 "
			+ "videoByteCount=7 dataBytesPerSecond=8 dataByteCount=9 playbackBytesPerSecond=10 droppedFrames=11 audioBufferLength=15 "
			+ "videoBufferLength=16 dataBufferLength=17 audioBufferByteLength=12 videoBufferByteLength=13 dataBufferByteLength=14 srtt=18 "
			+ "audioLossRate=19 videoLossRate=1e+21 metaData=null xmpData=null uri=null resourceName=null isLive=true",
			info.toString());
	}
}
