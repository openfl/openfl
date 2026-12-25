package;

import haxe.Timer;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.events.AsyncErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.events.StatusEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.Lib;
import openfl.net.LocalConnection;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;
#if (lime >= "8.4.0")
import haxe.io.Bytes;
import lime.net.LocalServer;
import lime.net.LocalSocket;
#end

/**
	Expected values are what Adobe AIR 32 gives, except where a test says
	otherwise.
**/
@:access(openfl.net.LocalConnection)
class LocalConnectionTest extends Test
{
	private static var nextName:Int = 0;

	private var connections:Array<LocalConnection>;
	private var name:String;
	// AIR collects one that nothing refers to, and its events never come
	private var senders:Array<LocalConnection>;

	public function setup()
	{
		connections = [];
		senders = [];
		// Another run of these tests may be going on at the same time
		name = "openfl_test_" + (nextName++) + "_" + Std.random(0x3FFFFFFF);
	}

	public function teardown()
	{
		for (connection in connections)
		{
			try
				connection.close()
			catch (e:Dynamic) {}
		}
	}

	// An object connected with a name, and what its methods and events say
	private function connect(connectionName:String, client:Dynamic):LocalConnection
	{
		var connection = new LocalConnection();
		connection.client = client;
		connection.connect(connectionName);
		connections.push(connection);
		return connection;
	}

	private function sender(log:Array<String>):LocalConnection
	{
		var connection = new LocalConnection();
		connection.addEventListener(StatusEvent.STATUS, function(event:StatusEvent)
		{
			Assert.isNull(event.code);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.equals(connection, event.target);
			log.push(event.level);
		});
		senders.push(connection);
		return connection;
	}

	private function throws(f:Void->Void, type:Class<Dynamic>, id:Int, message:String, ?pos:haxe.PosInfos):Void
	{
		try
		{
			f();
		}
		catch (e:Error)
		{
			Assert.isOfType(e, type, null, pos);
			Assert.equals(id, e.errorID, null, pos);
			Assert.equals("Error #" + id + ": " + message, e.message, null, pos);
			return;
		}

		Assert.fail("Nothing was thrown", pos);
	}

	private function check(expected:Array<String>, log:Array<String>, pos:haxe.PosInfos):Void
	{
		#if flash
		// In AIR a call may come before its status or after it, and differs from one run to the next
		for (statuses in [true, false])
		{
			var kind = function(entry:String) return (entry == "status" || entry == "error") == statuses;
			Assert.same(expected.filter(kind), log.filter(kind), true, null, null, pos);
		}
		#else
		Assert.same(expected, log, true, null, null, pos);
		#end
	}

	// Checks the log once it has as many entries as expected, and that no more follow
	private function expect(async:Async, log:Array<String>, expected:Array<String>, ?then:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var timer = new Timer(10);
		timer.run = function()
		{
			if (async.timedOut)
			{
				timer.stop();
				check(expected, log, pos);
				return;
			}

			if (log.length < expected.length) return;

			timer.stop();
			Timer.delay(function()
			{
				if (async.timedOut) return;
				check(expected, log, pos);
				if (then != null) then();
				async.done();
			}, 60);
		};
	}

	public function test_new_()
	{
		var connection = new LocalConnection();

		Assert.equals(connection, connection.client);
		Assert.isFalse(connection.isPerUser);
		Assert.isTrue(connection.domain.length > 0);
		Assert.equals(-1, connection.domain.indexOf(":"));
	}

	#if !html5
	public function test_domain()
	{
		var connection = new LocalConnection();
		#if flash
		Assert.equals("app#" + flash.desktop.NativeApplication.nativeApplication.applicationID, connection.domain);
		#else
		var application = Lib.application;

		if (application == null)
		{
			Assert.equals("localhost", connection.domain);
			return;
		}

		var id = application.meta.get("packageName");
		application.meta.set("packageName", "com.example.Domain");
		Assert.equals("app#com.example.Domain", connection.domain);
		application.meta.set("packageName", "");
		Assert.equals("localhost", connection.domain);
		application.meta.remove("packageName");
		Assert.equals("localhost", connection.domain);

		if (id != null) application.meta.set("packageName", id);
		#end
	}
	#end

	public function test_client()
	{
		var connection = new LocalConnection();
		var client = {};

		connection.client = client;
		Assert.equals(client, connection.client);

		for (value in ([null, 5, 1.5, "text", true] : Array<Dynamic>))
		{
			throws(function() connection.client = value, TypeError, 2004, "One of the parameters is invalid.");
			Assert.equals(client, connection.client);
		}

		connection.client = LocalConnectionTest;
		Assert.equals(LocalConnectionTest, connection.client);
	}

	public function test_connect()
	{
		var connection = new LocalConnection();
		connections.push(connection);

		throws(function() connection.connect(null), TypeError, 2007, "Parameter connectionName must be non-null.");
		throws(function() connection.connect(""), ArgumentError, 2085, "Parameter connectionName must be non-empty string.");
		throws(function() connection.connect("a:b"), ArgumentError, 2004, "One of the parameters is invalid.");
		throws(function() connection.connect(":" + name), ArgumentError, 2004, "One of the parameters is invalid.");
		throws(function() connection.close(), ArgumentError, 2083, "Close failed because the object is not connected.");

		connection.connect(name);
		throws(function() connection.connect(name), ArgumentError, 2082, "Connect failed because the object is already connected.");
		throws(function() connection.connect(name + "_2"), ArgumentError, 2082, "Connect failed because the object is already connected.");

		var other = new LocalConnection();
		connections.push(other);
		throws(function() other.connect(name), ArgumentError, 2082, "Connect failed because the object is already connected.");
		throws(function() other.connect(name.toUpperCase()), ArgumentError, 2082, "Connect failed because the object is already connected.");
		throws(function() other.close(), ArgumentError, 2083, "Close failed because the object is not connected.");

		// Not the same name, as this one belongs to no domain
		other.connect("_" + name);
		other.close();

		connection.close();
		throws(function() connection.close(), ArgumentError, 2083, "Close failed because the object is not connected.");

		other.connect(name.toUpperCase());
		throws(function() connection.connect(name), ArgumentError, 2082, "Connect failed because the object is already connected.");
	}

	public function test_isPerUser()
	{
		var lock = "The value of LocalConnection.isPerUser cannot be changed because it has already been locked by a call to LocalConnection.connect, .send, or .close.";
		var connection = new LocalConnection();
		connection.isPerUser = true;
		Assert.isTrue(connection.isPerUser);
		connection.allowDomain("*");
		connection.isPerUser = false;
		Assert.isFalse(connection.isPerUser);

		// A name that cannot be connected with leaves it open
		for (bad in [null, "", "a:b"])
		{
			try
				connection.connect(bad)
			catch (e:Error) {}
			connection.isPerUser = true;
			connection.isPerUser = false;
		}

		connection.connect(name);
		connections.push(connection);
		throws(function() connection.isPerUser = true, ArgumentError, 3316, lock);
		Assert.isFalse(connection.isPerUser);
		connection.isPerUser = false;

		var others:Array<LocalConnection->Void> = [
			function(connection) connection.connect(name), // a name in use
			function(connection) connection.close(),
			function(connection) connection.send(null, "method"),
			function(connection) connection.send(name, "send"),
			function(connection) connection.send(name, "method")
		];

		for (call in others)
		{
			connection = sender([]);
			connection.isPerUser = true;
			try
				call(connection)
			catch (e:Error) {}
			throws(function() connection.isPerUser = false, ArgumentError, 3316, lock);
			Assert.isTrue(connection.isPerUser);
		}
	}

	public function test_allowDomain()
	{
		var message = "Only String arguments are permitted for allowDomain and allowInsecureDomain.";
		var connection = new LocalConnection();

		#if (haxe_ver >= 4.2)
		throws(function() connection.allowDomain(null), ArgumentError, 2052, message);
		throws(function() connection.allowDomain("a", 5), ArgumentError, 2052, message);
		throws(function() connection.allowInsecureDomain(null), ArgumentError, 2052, message);
		throws(function() connection.allowInsecureDomain(5), ArgumentError, 2052, message);
		#end
		connection.allowDomain();
		connection.allowInsecureDomain();
		connection.allowDomain("a", "b", "*");
		connection.allowInsecureDomain("a", "b", "*");
		Assert.equals(connection, connection.client);
	}

	public function test_send_parameters()
	{
		var connection = sender([]);

		throws(function() connection.send(null, null), TypeError, 2007, "Parameter connectionName must be non-null.");
		throws(function() connection.send(null, ""), TypeError, 2007, "Parameter connectionName must be non-null.");
		throws(function() connection.send("", "send"), ArgumentError, 2085, "Parameter connectionName must be non-empty string.");
		throws(function() connection.send(name, null), TypeError, 2007, "Parameter methodName must be non-null.");
		throws(function() connection.send(name, ""), ArgumentError, 2085, "Parameter methodName must be non-empty string.");

		for (methodName in ["send", "connect", "close", "allowDomain", "allowInsecureDomain", "domain", "Send", "DOMAIN"])
		{
			throws(function() connection.send(name, methodName), ArgumentError, 2004, "One of the parameters is invalid.");
		}

		for (methodName in ["client", "isPerUser", "hasOwnProperty", "send2"])
		{
			connection.send(name, methodName);
		}

		#if !flash
		Assert.equals(4, connection.__messages.length);
		#end
	}

	/**
		AIR counts the names in the message too, so its limit lies some 40
		bytes lower: with an 8 letter name and a 1 letter method, the longest
		text it takes has 40912 letters.
	**/
	public function test_send_tooLarge()
	{
		var connection = sender([]);
		var message = "The AMF encoding of the arguments cannot exceed 40K.";
		var text = StringTools.rpad("", "x", 40000);

		var size = function(args:Array<Dynamic>)
		{
			var bytes = new ByteArray();
			bytes.objectEncoding = ObjectEncoding.AMF3;
			bytes.writeObject(args);
			return bytes.length;
		};

		// AIR takes a ByteArray of any length for a name nobody is connected with
		connect(name, {});

		var bytes = new ByteArray();
		bytes.length = 39 * 1024;
		connection.send(name, "method", bytes);
		bytes = new ByteArray();
		bytes.length = 41 * 1024;
		throws(function() connection.send(name, "method", bytes), ArgumentError, 2084, message);

		connection.send(name, "method", text);

		while (size([text]) < 40 * 1024)
			text += "x";

		Assert.equals(40 * 1024, size([text]));
		#if !flash
		connection.send(name, "method", text);
		#end
		throws(function() connection.send(name, "method", text + "x"), ArgumentError, 2084, message);
		throws(function() connection.send(name, "method", text, "y"), ArgumentError, 2084, message);
		#if !flash
		Assert.equals(3, connection.__messages.length);
		#end
	}

	@:timeout(5000)
	public function test_send_arguments(async:Async)
	{
		var log = [];
		var list = [1, 2];
		var bytes = new ByteArray();
		bytes.endian = Endian.BIG_ENDIAN;
		bytes.writeUTF("abc");

		connect(name, {
			method: function(a:Dynamic, b:Dynamic, c:Dynamic, d:Dynamic, e:Dynamic)
			{
				Assert.equals(1, a);
				Assert.equals(1.5, b);
				Assert.isTrue(c);
				Assert.equals("text", d);
				Assert.equals(2, e);
				log.push("called");
			},
			objects: function(a:Dynamic, b:Dynamic, c:Dynamic, d:Dynamic)
			{
				Assert.isNull(a);
				Assert.same([1, 2], b);
				Assert.notEquals(list, b);
				Assert.equals("y", c.x);
				Assert.equals(5, (cast d : ByteArray).length);
				Assert.equals("abc", (cast d : ByteArray).readUTF());
				log.push("called with objects");
			}
		});

		var connection = sender(log);
		// not more than five, which is all that it takes before Haxe 4.2
		connection.send(name, "method", 1, 1.5, true, "text", 2);
		connection.send(name, "objects", null, list, {x: "y"}, bytes);
		// What was sent is what the arguments were then
		list.push(3);
		Assert.equals(0, log.length);

		expect(async, log, ["status", "called", "status", "called with objects"]);
	}

	@:timeout(5000)
	public function test_send_order(async:Async)
	{
		var log = [];
		connect(name, {a: function(i:Int) log.push("a" + i)});
		connect("_" + name, {b: function(i:Int) log.push("b" + i)});

		var connection = sender(log);
		connection.send(name, "a", 1);
		connection.send("_" + name, "b", 2);
		connection.send(name, "a", 3);
		log.push("sent");

		expect(async, log, ["sent", "status", "a1", "status", "b2", "status", "a3"]);
	}

	@:timeout(5000)
	public function test_send_noMethod(async:Async)
	{
		var log = [];
		var receiver = connect(name, {number: 5, method: function() log.push("called")});
		receiver.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(_) log.push("asyncError"));

		var connection = sender(log);
		connection.send(name, "missing");
		connection.send(name, "number");
		connection.send(name, "METHOD");
		connection.send(name, "method");

		expect(async, log, ["status", "status", "status", "status", "called"]);
	}

	@:timeout(8000)
	public function test_send_names(async:Async)
	{
		var log = [];
		connect(name, {method: function(i:Int) log.push("plain" + i)});
		connect("_" + name, {method: function(i:Int) log.push("underscore" + i)});

		var connection = sender(log);
		var domain = connection.domain;
		connection.send(name.toUpperCase(), "method", 1);
		connection.send(domain + ":" + name, "method", 2);
		connection.send(domain.toUpperCase() + ":" + name, "method", 3);
		connection.send("_" + name.toUpperCase(), "method", 4);
		connection.send(domain + ":_" + name, "method", 5);
		connection.send("example.com:" + name, "method", 6);
		connection.send(":" + name, "method", 7);
		connection.send(name + ":", "method", 8);
		connection.send(name + "_nobody", "method", 9);

		expect(async, log, [
			"status", "plain1", "status", "plain2", "status", "plain3", "status", "underscore4", "error", "error", "error", "error", "error"
		]);
	}

	@:timeout(5000)
	public function test_send_fromListeners(async:Async)
	{
		var log = [];
		var connection:LocalConnection = null;

		connection = connect(name, {
			method: function(i:Int)
			{
				log.push("called" + i);
				if (i > 0) connection.send(name, "method", i - 1);
			}
		});
		connection.addEventListener(StatusEvent.STATUS, function(event:StatusEvent)
		{
			log.push(event.level);
			if (log.length == 1) connection.send(name, "missing");
		});
		connection.send(name, "method", 1);

		expect(async, log, ["status", "called1", "status", "status", "called0"]);
	}

	@:timeout(5000)
	public function test_client_replaced(async:Async)
	{
		var log = [];
		var receiver = connect(name, {method: function() log.push("old")});

		sender(log).send(name, "method");
		receiver.client = {method: function() log.push("new")};

		expect(async, log, ["status", "new"]);
	}

	@:timeout(5000)
	public function test_client_default(async:Async)
	{
		var log = [];
		var receiver = new Receiver(log);
		receiver.connect(name);
		connections.push(receiver);

		sender(log).send(name, "method", "argument");

		expect(async, log, ["status", "argument"]);
	}

	@:timeout(5000)
	public function test_close_beforeCall(async:Async)
	{
		var log = [];
		var receiver = connect(name, {method: function() log.push("called")});

		sender(log).send(name, "method");
		receiver.close();

		expect(async, log, ["error"]);
	}

	@:timeout(5000)
	public function test_close_inCall(async:Async)
	{
		var log = [];
		var receiver:LocalConnection = null;

		receiver = connect(name, {
			method: function()
			{
				log.push("called");
				receiver.close();
				receiver.close();
			}
		});
		receiver.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(event:AsyncErrorEvent)
		{
			Assert.equals("Error #2095: flash.net.LocalConnection was unable to invoke callback method.", event.text);
			Assert.equals(2083, event.errorID);
			Assert.equals(2083, (event.error : Error).errorID);
			log.push("asyncError");
		});

		var connection = sender(log);
		connection.send(name, "method");
		connection.send(name, "method");

		expect(async, log, ["status", "called", "asyncError", "error"]);
	}

	#if !flash
	// Not compared with AIR, where the call may have been made by then
	@:timeout(5000)
	public function test_close_inStatus(async:Async)
	{
		var log = [];
		var receiver = connect(name, {method: function() log.push("called")});
		var connection = sender(log);

		connection.addEventListener(StatusEvent.STATUS, function(_) receiver.close());
		connection.send(name, "method");

		expect(async, log, ["status"]);
	}
	#end

	@:timeout(5000)
	public function test_asyncError(async:Async)
	{
		var log = [];
		var receiver = connect(name, {
			boom: function() throw new Error("from the method"),
			text: function() throw "a text",
			method: function() log.push("called")
		});
		var errors:Array<AsyncErrorEvent> = [];
		receiver.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(event:AsyncErrorEvent)
		{
			Assert.equals(receiver, event.target);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			errors.push(event);
			log.push("asyncError");
		});

		var connection = sender(log);
		connection.send(name, "boom");
		connection.send(name, "text");
		connection.send(name, "method");

		expect(async, log, ["status", "asyncError", "status", "asyncError", "status", "called"], function()
		{
			Assert.equals("Error #2095: flash.net.LocalConnection was unable to invoke callback boom.", errors[0].text);
			Assert.equals("from the method", (errors[0].error : Error).message);
			Assert.equals(0, errors[0].errorID);
			Assert.equals("Error #2095: flash.net.LocalConnection was unable to invoke callback text.", errors[1].text);
			#if flash
			// Haxe 4.1 throws an Error with the text there
			Assert.isTrue(["a text", "Error: a text"].indexOf(Std.string(errors[1].error)) != -1);
			#else
			Assert.equals("a text", errors[1].error);
			#end
		});
	}

	#if integration
	@:timeout(5000)
	public function test_asyncError_noListener(async:Async)
	{
		var log = [];
		connect(name, {boom: function() throw new Error("from the method")});

		var events = Lib.current.loaderInfo.uncaughtErrorEvents;
		var onUncaught = function(event:UncaughtErrorEvent)
		{
			event.preventDefault();
			Assert.isTrue(event.bubbles);
			Assert.isTrue(event.cancelable);
			Assert.isOfType(event.error, AsyncErrorEvent);
			Assert.equals("from the method", ((event.error : AsyncErrorEvent).error : Error).message);
			log.push("uncaught");
		};
		events.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaught);

		var connection = sender(log);
		connection.send(name, "boom");
		connection.send(name, "missing");

		expect(async, log, ["status", "uncaught", "status"], function() events.removeEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaught));
	}
	#end

	#if (!integration && !flash)
	// Without an application there is no LoaderInfo to tell either
	@:timeout(5000)
	public function test_asyncError_noApplication(async:Async)
	{
		var log = [];
		connect(name, {boom: function() throw new Error("from the method"), method: function() log.push("called")});

		var connection = sender(log);
		connection.send(name, "boom");
		connection.send(name, "method");

		expect(async, log, ["status", "status", "called"]);
	}
	#end

	#if (integration && (lime >= "8.4.0") && !flash)
	/**
		The tests below stand in for another application with Lime's sockets,
		and run where an application dispatches the events of those. Two AIR
		applications gave the expected values.
	**/
	private static inline var STRANGER:String = "app#Com.Example.Stranger";

	private function encode(domain:String, methodName:String, args:Dynamic):Bytes
	{
		var bytes = LocalConnection.__createBytes();
		bytes.writeUTF(domain);
		bytes.writeUTF(methodName);
		bytes.writeObject(args);
		return bytes;
	}

	private function stranger(connectionName:String, messages:Array<Bytes>, log:Array<String>):Void
	{
		var socket = new LocalSocket();
		socket.onError.add(function(error) log.push("socket error " + error));
		socket.onClose.add(function() log.push("closed"));
		socket.onData.add(function(_) log.push("answered"));
		socket.connect(LocalConnection.__getSocketName(connectionName));
		for (message in messages)
			socket.send(message);
	}

	@:timeout(8000)
	public function test_receive_refused(async:Async)
	{
		var log = [];
		var receiver = connect("_" + name, {method: function() log.push("called")});
		receiver.allowDomain("app#com.example");
		receiver.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(event:SecurityErrorEvent)
		{
			Assert.equals(2047, event.errorID);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.equals("Error #2047: Security sandbox violation: LocalConnection.send: " + STRANGER + " cannot access " + receiver.domain + ".",
				event.text);
			log.push("refused");
		});

		stranger("_" + name, [encode(STRANGER, "method", [])], log);

		expect(async, log, ["refused", "answered"]);
	}

	@:timeout(8000)
	public function test_receive_allowed(async:Async)
	{
		var allow:Array<LocalConnection->Void> = [
			function(receiver) receiver.allowDomain("*"),
			function(receiver) receiver.allowDomain(STRANGER),
			function(receiver) receiver.allowDomain(STRANGER.toUpperCase()),
			function(receiver) receiver.allowDomain("example.com", STRANGER),
			function(receiver) receiver.allowInsecureDomain(STRANGER),
			function(receiver)
			{
				receiver.allowDomain(STRANGER);
				receiver.allowDomain("example.com");
				receiver.allowDomain();
			}
		];
		var log = [], answers = [], expected = [];

		for (i in 0...allow.length)
		{
			var receiver = connect("_" + name + i, {method: function(text:String) log.push(text)});
			allow[i](receiver);
			stranger("_" + name + i, [encode(STRANGER, "method", ["call " + i])], answers);
			expected.push("call " + i);
		}

		expect(async, answers, [for (_ in allow) "answered"], function()
		{
			log.sort(Reflect.compare);
			Assert.same(expected, log);
		});
	}

	@:timeout(8000)
	public function test_receive_ownDomain(async:Async)
	{
		var log = [];
		var receiver = connect(name, {method: function(a:Int, b:String) log.push("called " + a + b)});
		var message = encode(receiver.domain.toUpperCase(), "method", [1, "x"]);

		stranger((receiver.domain + ":" + name).toLowerCase(), [message, message], log);

		expect(async, log, ["called 1x", "called 1x", "answered", "answered"]);
	}

	@:timeout(8000)
	public function test_receive_notACall(async:Async)
	{
		var log = [];
		connect("_" + name, {method: function() log.push("called")}).allowDomain("*");
		stranger("_" + name, [Bytes.ofString("not a call"), encode(STRANGER, "method", [])], log);
		stranger("_" + name, [encode(STRANGER, "method", "not a list")], log);

		expect(async, log, ["closed", "closed"]);
	}

	@:timeout(8000)
	public function test_receive_closed(async:Async)
	{
		var log = [];
		var receiver:LocalConnection = null;
		receiver = connect("_" + name, {
			method: function()
			{
				log.push("called");
				receiver.close();
				// Connected again, but not for those who reached it before
				receiver.connect("_" + name + "_2");
			}
		});
		receiver.allowDomain("*");
		stranger("_" + name, [encode(STRANGER, "method", []), encode(STRANGER, "method", [])], log);

		// The call the receiver took still has its answer
		expect(async, log, ["called", "answered", "closed"]);
	}

	private function listen(connectionName:String, onData:LocalSocket->Bytes->Void):LocalServer
	{
		var server = new LocalServer();
		server.onConnect.add(function(socket) socket.onData.add(function(data) onData(socket, data)));
		Assert.isTrue(server.listen(LocalConnection.__getSocketName(connectionName)));
		return server;
	}

	@:timeout(8000)
	public function test_send_toOther(async:Async)
	{
		var log = [];
		var connection = sender(log);
		var server = listen("app#com.example.stranger:" + name.toLowerCase(), function(socket, data)
		{
			var bytes = LocalConnection.__createBytes(data);
			Assert.equals(connection.domain, bytes.readUTF());
			log.push(bytes.readUTF());
			log.push(Std.string(bytes.readObject()));
			socket.send(Bytes.alloc(1));
		});

		connection.send(STRANGER + ":" + name, "first", 1, "x");
		connection.send(STRANGER + ":" + name, "second");
		connection.send(STRANGER + ":" + name + "_nobody", "third");
		connection.send(STRANGER + ":" + name, "fourth", 4);

		expect(async, log, ["first", "[1,x]", "status", "second", "[]", "status", "error", "fourth", "[4]", "status"], function() server.close());
	}

	@:timeout(8000)
	public function test_send_connections(async:Async)
	{
		var log = [];
		var connection = sender(log);
		var server = new LocalServer();
		server.onConnect.add(function(socket)
		{
			log.push("connected");
			socket.onClose.add(function() log.push("closed"));
			socket.onData.add(function(_) socket.send(Bytes.alloc(1)));
		});
		Assert.isTrue(server.listen(LocalConnection.__getSocketName("_" + name.toLowerCase())));

		connection.send("_" + name, "first");
		connection.send("_" + name, "second");

		// One connection for both calls, that ends when none is left to make
		expect(async, log, ["connected", "status", "status", "closed"], function() server.close());
	}

	@:timeout(8000)
	public function test_send_otherCloses(async:Async)
	{
		var log = [];
		var server = listen("_" + name.toLowerCase(), function(socket, data)
		{
			log.push("closing");
			socket.close();
		});

		var connection = sender(log);
		connection.send("_" + name, "first");
		connection.send("_" + name, "second");

		expect(async, log, ["closing", "error", "closing", "error"], function() server.close());
	}

	@:timeout(8000)
	public function test_send_nobody(async:Async)
	{
		var log = [], other = [];
		var connection = sender(log);
		var time = Timer.stamp();

		for (i in 0...20)
			connection.send("_" + name, "method");
		connect("_" + name + "_2", {method: function() other.push("called")});
		connection.send("_" + name + "_2", "method");

		// The calls to nobody do not wait one after the other
		expect(async, log, [for (i in 0...20) "error"].concat(["status"]), function()
		{
			Assert.isTrue(Timer.stamp() - time < 4);
			Assert.same(["called"], other);
		});
	}

	public function test_connect_nameOfOther()
	{
		var server = listen("_" + name.toLowerCase(), function(_, _) {});
		var connection = new LocalConnection();
		connections.push(connection);

		throws(function() connection.connect("_" + name), ArgumentError, 2082, "Connect failed because the object is already connected.");
		server.close();
		connection.connect("_" + name);
		Assert.isTrue(LocalConnection.isSupported);
	}
	#end
}

private class Receiver extends LocalConnection
{
	private var log:Array<String>;

	public function new(log:Array<String>)
	{
		super();
		this.log = log;
	}

	@:keep public function method(text:String):Void
	{
		log.push(text);
	}
}
