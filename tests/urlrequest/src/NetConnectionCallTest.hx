package;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.ReferenceError;
import openfl.errors.TypeError;
import openfl.events.AsyncErrorEvent;
import openfl.events.NetStatusEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.net.NetConnection;
import openfl.net.ObjectEncoding;
import openfl.net.Responder;
import openfl.utils.ByteArray;
import openfl.utils.Namespace;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Test;

/**
	What a NetConnection sends to a Flash Remoting gateway and does with the
	answer. The bytes and events are what Adobe AIR 32 gave with a gateway on
	the same machine. No request is made here, so that this runs without an
	application: `NetConnectionServerTest` makes them, in AIR as well.
**/
@:access(haxe.Timer)
@:access(openfl.display.LoaderInfo)
@:access(openfl.display.DisplayObject)
@:access(openfl.net.NetConnection)
@:access(openfl.net._internal.RemotingGateway)
class NetConnectionCallTest extends Test
{
	private static inline var URI:String = "http://127.0.0.1/gateway";

	private var connection:NetConnection;
	private var log:Array<String>;

	public function setup():Void
	{
		log = [];
	}

	private function connect(encoding:ObjectEncoding = AMF0):Void
	{
		connection = new NetConnection();
		connection.objectEncoding = encoding;
		connection.client = {
			hello: function(value:Dynamic) log.push("hello " + Std.string(value))
		};
		listen();
		connection.connect(URI);
	}

	private function listen():Void
	{
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(event:NetStatusEvent)
		{
			var info = event.info;
			var text = info.code + " " + info.level;
			if (Reflect.hasField(info, "details")) text += " [" + info.description + "] [" + info.details + "]";
			log.push(text);
		});
	}

	private function respond(name:String):Responder
	{
		return new Responder(function(value:Dynamic) log.push(name + " result " + Std.string(value)),
			function(value:Dynamic) log.push(name + " status " + Std.string(value)));
	}

	private static function toHex(bytes:ByteArray):String
	{
		var text = new StringBuf();
		for (i in 0...(bytes.length : Int))
		{
			text.add(StringTools.hex(bytes[i], 2).toLowerCase());
		}
		return text.toString();
	}

	private static function fromHex(text:String):ByteArray
	{
		var bytes = new ByteArray();
		var digits = StringTools.replace(text, " ", "");
		for (i in 0...digits.length >> 1)
		{
			bytes.writeByte(Std.parseInt("0x" + digits.substr(i * 2, 2)));
		}
		return bytes;
	}

	private function sent():String
	{
		return toHex(connection.__gateway.__takeCalls());
	}

	/** Makes the calls A and B, and gives this packet as the answer to them. **/
	private function answer(hex:String, encoding:ObjectEncoding = AMF0, status:Int = 200):String
	{
		log = [];
		connect(encoding);
		connection.call("svc.m", respond("A"), 1);
		connection.call("svc.m2", respond("B"));
		var gateway = connection.__gateway;
		var responders = gateway.__responders;
		gateway.__takeCalls();
		gateway.__receive(status, hex != null ? fromHex(hex) : null, responders);
		return log.join(", ");
	}

	private static function text(value:String):String
	{
		return StringTools.hex(value.length, 4) + toHex(fromText(value));
	}

	private static function fromText(value:String):ByteArray
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes(value);
		return bytes;
	}

	private static function message(target:String, body:String, length:String = null):String
	{
		return text(target) + text("null") + (length != null ? length : StringTools.hex(body.length >> 1, 8)) + body;
	}

	private static function packet(messages:Array<String>, headers:String = "0000", version:String = "0000"):String
	{
		return version + headers + StringTools.hex(messages.length, 4) + messages.join("");
	}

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

	public function test_call_bytes()
	{
		connect();
		connection.call("svc.m", respond("A"), 1);
		connection.call("svc.m2", respond("B"));
		Assert.equals("0000" + "0000" + "0002" + "00057376632e6d" + "00022f31" + "0000000e" + "0a00000001" + "003ff0000000000000" + "00067376632e6d32" + "00022f32"
			+ "00000005" + "0a00000000", sent());

		// the numbers go on, and nothing is sent twice
		connection.call("svc.again", respond("C"));
		Assert.equals("00000000000100097376632e616761696e00022f33000000050a00000000", sent());
	}

	public function test_call_without_responder()
	{
		connect();
		connection.call("a.b", null, 1, "x", null, true);
		connection.call("c", respond("C"));
		Assert.equals("0000000000020003612e6200012f000000150a00000004003ff000000000000002000178050101" + "00016300022f31000000050a00000000", sent());
	}

	public function test_call_amf3()
	{
		connect(AMF3);
		connection.call("a", respond("A"), 1, "x", {a: 1}, [1, 2]);
		connection.call("b", respond("B"));
		Assert.equals("00030000000200016100022f31000000230a00000004003ff000000000000002000178110a0b010361040101110905010401040200016200022f32000000050a00000000",
			sent());
	}

	public function test_call_encoding_is_that_of_connect()
	{
		connect(AMF0);
		connection.objectEncoding = AMF3;
		Assert.equals(AMF3, connection.objectEncoding);
		connection.call("a", respond("A"), 1);
		Assert.equals("00000000000100016100022f310000000e0a00000001003ff0000000000000", sent());
	}

	// the body of a call without a responder
	private function body(args:Array<Dynamic>):String
	{
		connection.__gateway.call("v", null, args);
		var hex = sent();
		Assert.equals("00000001000176" + "00012f", hex.substr(4, 20));
		Assert.equals((hex.length - 32) >> 1, Std.parseInt("0x" + hex.substr(24, 8)));
		return hex.substr(32);
	}

	public function test_values_amf0()
	{
		connect(AMF0);
		Assert.equals("0a00000005" + "0101" + "003ff8000000000000" + "00bff0000000000000" + "05" + "02000174", body([true, 1.5, -1, null, "t"]));
		Assert.equals("0a00000001" + "0300016b003ff0000000000000000009", body([{k: 1}]));
		Assert.equals("0a00000001" + "03" + "0005666978656401" + "00" + "00066c656e677468003ff0000000000000" + "000130003ff0000000000000" + "000009",
			body([Vector.ofArray([1])]));
		Assert.equals("0a00000001" + "06", body([function() {}]));
		Assert.equals("0a00000001" + "06", body([new Namespace("x")]));
		Assert.equals("0a00000001" + "0a00000003" + "003ff0000000000000" + "02000161" + "0a00000001004000000000000000", body([[1, "a", ([2] : Dynamic)]]));
		Assert.equals("0a00000001" + "0a00000000", body([[]]));
		Assert.equals("0a00000001" + "0300016203000163003ff0000000000000000009000009", body([{b: {c: 1}}]));
		Assert.equals("0a00000002" + "03" + "000162003ff0000000000000" + "000009" + "0a00000001" + "06", body([{f: function() {}, b: 1}, [function() {}]]));
	}

	public function test_values_amf3()
	{
		connect(AMF3);
		Assert.equals("0a00000005" + "0101" + "003ff8000000000000" + "00bff0000000000000" + "05" + "02000174", body([true, 1.5, -1, null, "t"]));
		var bytes = new ByteArray();
		bytes.writeByte(7);
		Assert.equals("0a00000001" + "110c0307", body([bytes]));
		// a Vector does not know what it is one of when OpenFL is used from JavaScript
		Assert.equals("0a00000001" + #if (openfljs && js) "11100300010401" #else "110d030000000001" #end, body([Vector.ofArray([1])]));
		Assert.equals("0a00000001" + "1100", body([function() {}]));
		Assert.equals("0a00000001" + "06", body([new Namespace("x")]));
		Assert.equals("0a00000001" + "1109070104010603610903010402", body([[1, "a", ([2] : Dynamic)]]));
		Assert.equals("0a00000001" + "110a0b0103620a01036304010101", body([{b: {c: 1}}]));
	}

	public function test_values_references()
	{
		var array = [5];
		var member = {a: [1]};
		connect(AMF0);
		Assert.equals("0a00000004" + "0a00000001004014000000000000" + "070000" + "030001610a00000001003ff0000000000000000009" + "070000",
			body([array, array, member, array]));
		// each call has its own
		Assert.equals("0a00000001" + "0a00000001004014000000000000", body([array]));

		connect(AMF3);
		Assert.equals("0a00000004" + "110903010405" + "110900" + "110a0b010361090301040101" + "110900", body([array, array, member, array]));
		var object = {b: "text"};
		// a string that is an argument is AMF0, and not in the table
		Assert.equals("0a00000003" + "110a0b01036206097465787401" + "110a00" + "02000474657874", body([object, object, "text"]));
		Assert.equals("0a00000001" + "110a0b01036206097465787401", body([object]));
	}

	public function test_values_are_taken_at_the_call()
	{
		connect();
		var value = {a: 1};
		connection.addHeader("h", false, value);
		connection.call("a", respond("A"), value);
		value.a = 2;
		connection.call("b", respond("B"), value);
		Assert.equals("0000" + "0001" + "0001680000000010" + "03000161003ff0000000000000000009" + "0002" + "00016100022f31000000150a00000001"
			+ "03000161003ff0000000000000000009" + "00016200022f32000000150a00000001" + "03000161004000000000000000000009", sent());
	}

	public function test_call_that_cannot_be_written()
	{
		connect();
		Assert.raises(function() connection.call("a", respond("A"), haxe.ds.Option.None), ArgumentError);
		Assert.equals(2004, errorID(function() connection.addHeader("h", false, haxe.ds.Option.None)));
		connection.call("b", respond("B"));
		Assert.equals("00000000000100016200022f31000000050a00000000", sent());
	}

	public function test_call_names()
	{
		connect();
		connection.call(null, respond("A"));
		connection.call("", respond("B"));
		Assert.equals("00000000000200046e756c6c00022f31000000050a00000000000000022f32000000050a00000000", sent());
	}

	public function test_call_not_connected()
	{
		connection = new NetConnection();
		connection.call("a", respond("A"));
		connection.addHeader("early", false, 1);
		connection.connect(null);
		connection.call("a", respond("A"));
		connection.close();
		connection.call("a", respond("A"));
		connection.objectEncoding = AMF0;
		connection.connect(URI);
		connection.call("a", respond("A"));
		// neither the calls nor the header
		Assert.equals("00000000000100016100022f31000000050a00000000", sent());
	}

	public function test_addHeader()
	{
		connect();
		connection.addHeader("h1", true, "v");
		connection.addHeader("h2");
		connection.addHeader("h3", false, {a: 1});
		connection.call("a", respond("A"));
		Assert.equals("00000003000268310100000004020001760002683200000000010500026833000000001003000161003ff0000000000000000009000100016100022f31000000050a00000000",
			sent());

		// they stay, and a new one takes the place of one with its name
		connection.addHeader("h1", false, "w");
		connection.addHeader("h3");
		connection.call("c", respond("C"));
		Assert.equals("00000003000268310000000004020001770002683200000000010500026833000000000105000100016300022f32000000050a00000000", sent());
	}

	public function test_addHeader_after_the_call()
	{
		connect();
		connection.call("a", respond("A"));
		connection.addHeader("late", false, 1);
		connection.call("b", respond("B"));
		Assert.equals("0000000100046c6174650000000009003ff0000000000000000200016100022f31000000050a0000000000016200022f32000000050a00000000", sent());
	}

	public function test_addHeader_names()
	{
		connect();
		connection.addHeader(null, false, 1);
		connection.addHeader("", false, 1);
		connection.addHeader("a", false, 1);
		connection.addHeader("A", false, 2);
		connection.addHeader("b", false, 3);
		connection.addHeader("a", true);
		connection.call("a", respond("A"));
		Assert.equals("00000002" + "000161010000000105" + "0001620000000009004008000000000000" + "000100016100022f31000000050a00000000", sent());
	}

	public function test_addHeader_amf3()
	{
		connect(AMF3);
		connection.addHeader("h1", true, {a: 1});
		connection.call("a", respond("A"));
		Assert.equals("00030001000268310100000009110a0b010361040101000100016100022f31000000050a00000000", sent());
	}

	public function test_addHeader_connect()
	{
		connect();
		connection.addHeader("h", false, 1);
		connection.connect(URI);
		connection.call("b", respond("B"));
		Assert.equals("00000000000100016200022f31000000050a00000000", sent());
	}

	public function test_result()
	{
		var results = [message("/1/onResult", "0200016f"), message("/2/onResult", "05")];
		Assert.equals("A result o, B result null", answer(packet(results)));
		// the length is not used, and bytes after the last are no fault
		Assert.equals("A result 1", answer(packet([message("/1/onResult", "003ff0000000000000", "ffffffff")])));
		Assert.equals("A result 1, B result 2",
			answer(packet([
				message("/1/onResult", "003ff0000000000000", "00000003"),
				message("/2/onResult", "004000000000000000", "0000001e")
			]) + "010203"));
		Assert.equals("A result 1, A result 2", answer(packet([message("/1/onResult", "003ff0000000000000"), message("/1/onResult", "004000000000000000")])));
	}

	public function test_result_targets()
	{
		var number = "003ff0000000000000";
		for (target in ["/1/onResult", "1/onResult", "//1/onResult", "a/1/onResult"])
		{
			Assert.equals("A result 1", answer(packet([message(target, number)])), target);
		}
		for (target in ["/1/onResult/x", "/1/onresult", "/1/ onResult", "/1x/onResult", "/1//onResult", "/ 1/onResult", "/1/x/onResult", "/1.0/onResult",
			"/99/onResult", "/1/onFoo", "/1/onDebugEvents", "/1", "hello/x", "nomethod"])
		{
			Assert.equals("B result 1", answer(packet([message(target, number), message("/2/onResult", number)])), target);
		}
	}

	public function test_status()
	{
		Assert.equals("A status bad", answer(packet([message("/1/onStatus", "020003626164")])));

		connect();
		var gateway = connection.__gateway;
		connection.call("a", new Responder(function(value:Dynamic) log.push("result")));
		connection.call("b", new Responder(null, null));
		var responders = gateway.__responders;
		gateway.__takeCalls();
		log = [];
		gateway.__receive(200, fromHex(packet([message("/1/onStatus", "05"), message("/2/onResult", "05"), message("/2/onStatus", "05")])), responders);
		Assert.equals(0, log.length);
	}

	public function test_result_amf3()
	{
		var object = "110a0b010361040501";
		for (version in ["0000", "0001", "0002", "0003"])
		{
			log = [];
			connect(AMF3);
			var value:Dynamic = null;
			connection.call("a", new Responder(function(result:Dynamic)
			{
				log.push("A");
				value = result;
			}));
			connection.call("b", respond("B"));
			var gateway = connection.__gateway;
			var responders = gateway.__responders;
			gateway.__takeCalls();
			gateway.__receive(200, fromHex(packet([message("/1/onResult", object), message("/2/onResult", "003ff0000000000000")], "0000", version)), responders);
			Assert.equals("A,B result 1", log.join(","), version);
			Assert.equals("a", Reflect.fields(value).join(","), version);
			Assert.equals(5, value.a, version);
		}
		Assert.equals("A result 5", answer(packet([message("/1/onResult", "110405")]), AMF3));

		// the objects and strings of one message have one table
		connect(AMF3);
		var gateway = connection.__gateway;
		var result:Array<Dynamic> = null;
		connection.call("a", new Responder(function(value:Dynamic) result = value));
		var responders = gateway.__responders;
		gateway.__takeCalls();
		gateway.__receive(200, fromHex(packet([message("/1/onResult", "0a00000003" + "110a0b01036106036201" + "110a00" + "110602")], "0000", "0003")),
			responders);
		Assert.equals(3, result.length);
		Assert.equals("b", result[0].a);
		Assert.equals(result[0], result[1]);
		Assert.equals("b", result[2]);
	}

	public function test_version()
	{
		var results = [message("/1/onResult", "05"), message("/2/onResult", "05")];
		var bad = "NetConnection.Call.BadVersion error [] []";
		for (version in ["0001", "0002", "0003", "0005"])
		{
			Assert.equals(bad, answer(packet(results, "0000", version)), version);
		}
		Assert.equals(bad, answer(packet(results, "0000", "0005"), AMF3));
		// "<html>hi</html>"
		Assert.equals(bad, answer("3c68746d6c3e68693c2f68746d6c3e"));
		Assert.equals("", answer(packet(results, "0000", "0100")));
	}

	public function test_empty()
	{
		for (hex in ["", "05", "0005", "000000", "00050000", "00000001", "0000000000", "0000000100", "000000000000", "000000000001", "000000010002"])
		{
			Assert.equals("", answer(hex), hex);
		}
		Assert.equals("A result null", answer("000000000003" + message("/1/onResult", "05")));
	}

	public function test_underflow()
	{
		var error = "Client.Data.UnderFlow error [] []";
		Assert.equals(error, answer("00000000000100"));
		var results = packet([message("/1/onResult", "0200016f"), message("/2/onResult", "020003722f32")]);
		for (cut in [1, 3, 5, 8])
		{
			Assert.equals("A result o, " + error, answer(results.substr(0, results.length - cut * 2)), Std.string(cut));
		}
		// a value of no known kind is one byte, and what follows it no message
		results = packet([message("/1/onResult", "7f01"), message("/2/onResult", "7f01")]);
		Assert.equals("A result null, " + error, answer(results));
		// AMF3 is no known kind on a connection with AMF0
		results = packet([message("/1/onResult", "110405"), message("/2/onResult", "110405")]);
		Assert.equals("A result null, " + error, answer(results));
	}

	public function test_failed()
	{
		Assert.equals('NetConnection.Call.Failed error [HTTP: Status 404] [$URI]', answer(null, AMF0, 404));
		Assert.equals('NetConnection.Call.Failed error [HTTP: Status 400] [$URI]', answer(packet([message("/1/onResult", "05")]), AMF0, 400));
		Assert.equals('NetConnection.Call.Failed error [HTTP: Failed] [$URI]', answer(null, AMF0, 0));
		var results = packet([message("/1/onResult", "05")]);
		Assert.equals("A result null", answer(results, AMF0, 299));
		Assert.equals("", answer(results, AMF0, 300));
		Assert.equals("", answer(results, AMF0, 399));
	}

	public function test_client()
	{
		var number = "003ff0000000000000";
		var header = "0001" + text("hello") + "00" + "00000009" + number;
		Assert.equals("hello 1, A result 1", answer(packet([message("/1/onResult", number)], header)));
		Assert.equals("hello 1, A result 1", answer(packet([message("hello", number), message("/1/onResult", number)])));
		// one argument, also if it is an array
		Assert.equals("hello [1,2]", answer(packet([message("hello", "0a00000002" + number + "004000000000000000")])));
	}

	/** Gives these headers and messages to a client, or to the connection itself, and returns the errors that follow. **/
	private function callClient(client:Dynamic, headers:Array<String>, messages:Array<String>):Array<AsyncErrorEvent>
	{
		connect();
		var errors:Array<AsyncErrorEvent> = [];
		connection.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(event:AsyncErrorEvent) errors.push(event));
		connection.client = client != null ? client : connection;
		connection.__gateway.__takeCalls();
		connection.__gateway.__receive(200, fromHex(packet(messages, StringTools.hex(headers.length, 4) + headers.join(""))), new Map());
		return errors;
	}

	private static function header(name:String, mustUnderstand:Bool):String
	{
		return text(name) + (mustUnderstand ? "01" : "00") + "00000001" + "05";
	}

	public function test_client_error()
	{
		var error = new Error("mine");
		var client = {
			a: function(value:Dynamic) throw error,
			b: 5
		};
		// a plain object has no `c`, which is no error
		for (headers in [true, false])
		{
			var errors = headers ? callClient(client, [header("a", true), header("b", false), header("c", true)], []) : callClient(client, [],
				[message("a", "05"), message("b", "05"), message("c", "05")]);
			Assert.equals(2, errors.length);
			Assert.isFalse(errors[0].bubbles);
			Assert.isFalse(errors[0].cancelable);
			Assert.equals("Error #2095: flash.net.NetConnection was unable to invoke callback a.", errors[0].text);
			Assert.equals(error, errors[0].error);
			Assert.equals("Error #2095: flash.net.NetConnection was unable to invoke callback b.", errors[1].text);
			Assert.isTrue((errors[1].error is TypeError));
			Assert.equals(1006, errors[1].error.errorID);
		}
	}

	public function test_client_of_a_class()
	{
		var client = new ClientOfAClass();
		var errors = callClient(client, [header("hello", false)], [message("hello", "05"), message("gone", "05")]);
		Assert.equals(0, client.count);
		Assert.equals(0, errors.length);

		errors = callClient(client, [header("hello", true), header("gone", true), header("count", true), header("gone", false)], []);
		Assert.equals(1, client.count);
		Assert.equals(2, errors.length);
		Assert.equals("Error #2095: flash.net.NetConnection was unable to invoke callback gone.", errors[0].text);
		Assert.isTrue((errors[0].error is ReferenceError));
		Assert.equals(1069, errors[0].error.errorID);
		Assert.equals(1006, errors[1].error.errorID);
	}

	public function test_client_is_the_connection()
	{
		callClient(null, [header("close", false)], [message("close", "05")]);
		Assert.equals(URI, connection.uri);

		// a server may set headers, but not call what AIR does not have
		var errors = callClient(null, [text("addHeader") + "01" + "00000004" + "02000173", header("__disconnect", true), header("get_uri", true),
			header("uri", true)], []);
		Assert.equals("1069,1069,1006", [for (event in errors) event.error.errorID].join(","));
		connection.call("b", respond("B"));
		Assert.equals("00000001000173000000000105000100016200022f31000000050a00000000", sent());
	}

	public function test_connect()
	{
		connect();
		Assert.equals(0, log.length);
		Assert.isFalse(connection.connected);
		Assert.equals(URI, connection.uri);
		Assert.equals(2126, errorID(function() read(connection.protocol)));

		connection.connect(URI + "/2");
		Assert.equals("NetConnection.Connect.Closed status", log.join(","));
		Assert.equals(URI + "/2", connection.uri);

		log = [];
		connection.connect(null);
		Assert.equals("NetConnection.Connect.Closed status,NetConnection.Connect.Success status", log.join(","));
		Assert.isTrue(connection.connected);

		log = [];
		connection.connect(URI);
		Assert.equals("NetConnection.Connect.Closed status", log.join(","));
		Assert.isFalse(connection.connected);
	}

	// Media servers are not supported, so what follows is what comes in AIR when there is none
	public function test_connect_media_server()
	{
		connect();
		for (uri in ["rtmp://127.0.0.1/a", "RTMPS://127.0.0.1/a", " rtmpte://127.0.0.1/a", "rtmfp://127.0.0.1/a"])
		{
			connection.close();
			log = [];
			connection.connect(uri);
			Assert.isNull(connection.__gateway, uri);
			Assert.equals(0, log.length);
			Assert.equals(uri, connection.uri);
			var timer = connection.__connectTimer;
			Assert.notNull(timer);
			if (timer == null) continue;
			timer.run();
			Assert.equals("NetConnection.Connect.Failed error", log.join(","));
			Assert.isFalse(connection.connected);
			connection.close();
			Assert.equals(1, log.length);

			// nor does it fail after it was closed
			connection.connect(uri);
			connection.close();
			Assert.equals("NetConnection.Connect.Failed error,NetConnection.Connect.Closed status", log.join(","));
			Assert.isNull(connection.__connectTimer);
			connection.close();
			Assert.equals(2, log.length);
		}

		for (uri in ["rtmpx://127.0.0.1/a", "rtmp ://127.0.0.1/a"])
		{
			connection.connect(uri);
			Assert.notNull(connection.__gateway, uri);
		}
	}

	#if !(js && html5) // where the browser says what it can take
	public function test_address()
	{
		Assert.equals("http://127.0.0.1/A", openfl.net._internal.RemotingGateway.__getAddress(" HTTP://127.0.0.1/A"));
		Assert.equals("https://127.0.0.1/A", openfl.net._internal.RemotingGateway.__getAddress("https://127.0.0.1/A"));
		Assert.isNull(openfl.net._internal.RemotingGateway.__getAddress("http ://127.0.0.1/A"));
		Assert.isNull(openfl.net._internal.RemotingGateway.__getAddress("A"));
	}

	public function test_send_to_other_protocols()
	{
		connect();
		for (uri in ["ftp://127.0.0.1/a", "gateway", "httpx://127.0.0.1/a"])
		{
			connection.connect(uri);
			connection.call("a", respond("A"));
			log = [];
			connection.__gateway.__send();
			Assert.equals("NetConnection.Call.Failed error [HTTP: Failed] [" + uri + "]", log.join(","));
			Assert.equals(0, connection.__gateway.requestCount);
		}
	}
	#end

	#if neko
	public function test_calls_of_a_frame_are_sent_once()
	{
		connect();
		var count = countTimers();
		connection.call("a", respond("A"));
		Assert.equals(count + 1, countTimers());
		connection.call("b", respond("B"));
		Assert.equals(count + 1, countTimers());
		connection.__gateway.__takeCalls();
		connection.call("c", respond("C"));
		Assert.equals(count + 2, countTimers());
		haxe.Timer.sRunningTimers.splice(count, 2);
	}

	private static function countTimers():Int
	{
		#if (lime_threads && lime >= "8.4.0")
		// new timers wait in a queue there until the next update
		lime._internal.backend.native.NativeTimers.take();
		#end
		return haxe.Timer.sRunningTimers.length;
	}
	#end

	public function test_uncaught()
	{
		var loaderInfo = Lib.current.__loaderInfo;
		if (loaderInfo == null)
		{
			// there is nothing to tell of it yet
			connect();
			connection = new NetConnection();
			connection.connect(URI);
			connection.__gateway.__takeCalls();
			connection.__gateway.__receive(404, null, new Map());
			Assert.equals(0, log.length);
			Lib.current.__loaderInfo = openfl.display.LoaderInfo.create(null);
		}
		var events:Array<UncaughtErrorEvent> = [];
		var listener = function(event:UncaughtErrorEvent)
		{
			events.push(event);
			event.preventDefault();
		};
		Lib.current.__loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, listener);

		// what is no error is lost
		connection = new NetConnection();
		connection.connect(null);
		connection.close();
		Assert.equals(0, events.length);

		connection.connect(URI);
		connection.client = {b: 5};
		connection.__gateway.__takeCalls();
		connection.__gateway.__receive(200, fromHex(packet([message("b", "05")])), new Map());
		Assert.equals(1, events.length);
		Assert.isTrue((events[0].error is AsyncErrorEvent));
		Assert.isTrue(events[0].bubbles);
		Assert.isTrue(events[0].cancelable);

		connection.__gateway.__takeCalls();
		connection.__gateway.__receive(404, null, new Map());
		Assert.equals(2, events.length);
		var event:NetStatusEvent = events[1].error;
		Assert.equals("NetConnection.Call.Failed", event.info.code);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);

		listen();
		connection.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(_) log.push("async"));
		connection.__gateway.__takeCalls();
		connection.__gateway.__receive(200, fromHex(packet([message("b", "05")])), new Map());
		connection.__gateway.__takeCalls();
		connection.__gateway.__receive(500, null, new Map());
		Assert.equals("async,NetConnection.Call.Failed error [HTTP: Status 500] [" + URI + "]", log.join(","));
		Assert.equals(2, events.length);

		Lib.current.__loaderInfo.uncaughtErrorEvents.removeEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, listener);
		Lib.current.__loaderInfo = loaderInfo;
	}

	public function test_result_error_without_stage()
	{
		if (Lib.current.stage != null)
		{
			// NetConnectionServerTest has what follows there
			Assert.pass();
			return;
		}
		connect();
		var error = new Error("mine");
		connection.call("a", new Responder(function(value:Dynamic) throw error));
		var responders = connection.__gateway.__responders;
		connection.__gateway.__takeCalls();
		var caught:Dynamic = null;
		try
		{
			connection.__gateway.__receive(200, fromHex(packet([message("/1/onResult", "05")])), responders);
		}
		catch (e:Dynamic)
		{
			caught = e;
		}
		Assert.equals(error, caught);
	}

	// it can connect again after a listener that failed
	public function test_connect_after_error_in_listener()
	{
		connection = new NetConnection();
		var error = new Error("mine");
		var listener = function(_) throw error;
		connection.addEventListener(NetStatusEvent.NET_STATUS, listener);
		var caught:Dynamic = null;
		try
		{
			connection.connect(null);
		}
		catch (e:Dynamic)
		{
			caught = e;
		}
		Assert.equals(error, caught);
		connection.removeEventListener(NetStatusEvent.NET_STATUS, listener);
		connection.connect(null);
		Assert.isTrue(connection.connected);
	}

	public function test_connect_again_under_way()
	{
		connect();
		connection.call("a", respond("A"));
		var first = connection.__gateway;
		var responders = first.__responders;
		first.__takeCalls();
		connection.connect(URI + "/2");
		connection.call("b", respond("B"));
		var second = connection.__gateway;
		var others = second.__responders;
		Assert.equals("00000000000100016200022f31000000050a00000000", sent());

		// both are the first call of their connection
		log = [];
		second.__receive(200, fromHex(packet([message("/1/onResult", "05")])), others);
		first.__receive(200, fromHex(packet([message("/1/onResult", "05")])), responders);
		Assert.equals("B result null,A result null", log.join(","));
	}

	public function test_close()
	{
		var closed = "NetConnection.Connect.Closed status";
		var empty = " status [] []";
		connect();
		connection.close();
		Assert.equals(closed + "," + empty, log.join(","));
		Assert.isNull(connection.uri);
		connection.close();
		Assert.equals(2, log.length);

		// a call that was not sent yet is none that is under way
		connect();
		connection.call("a", respond("A"));
		var gateway = connection.__gateway;
		log = [];
		connection.close();
		Assert.equals(closed + "," + empty, log.join(","));
		Assert.equals(1, gateway.__messages.length);

		connect();
		connection.call("a", respond("A"));
		gateway = connection.__gateway;
		var responders = gateway.__responders;
		gateway.__takeCalls();
		log = [];
		connection.close();
		Assert.equals(closed + "," + empty + "," + empty, log.join(","));

		// the answer still comes, and has no address to name
		log = [];
		gateway.__receive(200, fromHex(packet([message("/1/onResult", "05")])), responders);
		gateway.__takeCalls();
		gateway.__receive(404, null, responders);
		Assert.equals("A result null,NetConnection.Call.Failed error [HTTP: Status 404] []", log.join(","));

		connect();
		connection.call("a", respond("A"));
		gateway = connection.__gateway;
		gateway.__takeCalls();
		gateway.__receive(200, fromHex(""), new Map());
		log = [];
		connection.close();
		Assert.equals(closed + "," + empty, log.join(","));
	}
}

private class ClientOfAClass
{
	public var count:Int = 0;

	public function new() {}

	@:keep public function hello(value:Dynamic):Void
	{
		count++;
	}
}
#end
