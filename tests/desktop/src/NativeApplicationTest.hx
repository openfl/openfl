package;

import openfl.Lib;
import openfl.desktop.Clipboard;
import openfl.desktop.ClipboardFormats;
import openfl.desktop.DockIcon;
import openfl.desktop.InteractiveIcon;
import openfl.desktop.InvokeEventReason;
import openfl.desktop.NativeApplication;
import openfl.desktop.SystemIdleMode;
import openfl.desktop.SystemTrayIcon;
import openfl.display.InteractiveObject;
import openfl.display.Sprite;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.TextEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.display.NativeWindow;
import openfl.display.Window;
import openfl.utils._internal.Lib as InternalLib;
import openfl.xml.XML;
#end

/**
	What the commands do and return, and the values of the properties, are what AIR 32 gives on Windows.
**/
#if !flash
@:access(openfl.desktop.Clipboard)
@:access(openfl.desktop.NativeApplication)
@:access(openfl.display.NativeWindow)
@:access(openfl.display.Stage)
#end
class NativeApplicationTest extends Test
{
	private var application:NativeApplication;
	private var clipboard:Clipboard;
	private var events:Array<String>;
	private var previousText:String;
	private var parent:Sprite;
	private var sprite:Sprite;
	private var textField:TextField;
	private var usable:Bool;

	public function setup():Void
	{
		application = NativeApplication.nativeApplication;
		events = [];
		usable = true;

		#if flash
		// AIR has the system's clipboard only. Text on it is put back, and with anything else on it, it is left alone
		clipboard = Clipboard.generalClipboard;
		for (format in clipboard.formats)
		{
			if (format != Std.string(ClipboardFormats.TEXT_FORMAT)) usable = false;
		}
		previousText = usable ? clipboard.getData(ClipboardFormats.TEXT_FORMAT) : null;
		Lib.current.stage.nativeWindow.activate();
		#else
		// A clipboard of the test's own, so that the system's is left alone
		Clipboard.__generalClipboard = clipboard = new Clipboard();
		var stage = TestStage.get();
		var window:NativeWindow = Type.createEmptyInstance(NativeWindow);
		window.__window = cast stage.window;
		application.__activeWindow = window;
		#end

		parent = new Sprite();
		sprite = new Sprite();
		textField = new TextField();
		textField.type = TextFieldType.INPUT;
		parent.addChild(sprite);
		parent.addChild(textField);
		TestStage.get().addChild(parent);

		for (type in [Event.COPY, Event.CUT, Event.PASTE, Event.CLEAR, Event.SELECT_ALL, Event.CHANGE])
		{
			parent.addEventListener(type, noteEvent);
		}
		parent.addEventListener(TextEvent.TEXT_INPUT, noteTextInput);
	}

	public function teardown():Void
	{
		setFocus(null);
		TestStage.get().removeChild(parent);
		application.idleThreshold = 300;
		application.systemIdleMode = SystemIdleMode.NORMAL;
		application.executeInBackground = false;

		#if flash
		if (usable)
		{
			clipboard.clear();
			if (previousText != null) clipboard.setData(ClipboardFormats.TEXT_FORMAT, previousText);
		}
		#else
		Clipboard.__generalClipboard = null;
		application.__activeWindow = null;
		#end
	}

	private function isClipboardInUse():Bool
	{
		if (!usable) Assert.pass();
		return !usable;
	}

	private function noteEvent(event:Event):Void
	{
		events.push(event.type + (event.bubbles ? " bubbles" : "") + (event.cancelable ? " cancelable" : ""));
	}

	private function noteTextInput(event:TextEvent):Void
	{
		events.push("textInput " + event.text + (event.cancelable ? " cancelable" : ""));
	}

	private function clipboardText():String
	{
		return clipboard.getData(ClipboardFormats.TEXT_FORMAT);
	}

	private function setFocus(object:InteractiveObject):Void
	{
		#if flash
		TestStage.get().focus = object;
		#else
		// Without its events, as the window of the test's stage takes no text input
		TestStage.get().__focus = object;
		#end
	}

	private function focus(object:InteractiveObject):Void
	{
		setFocus(object);
		clipboard.clear();
		clipboard.setData(ClipboardFormats.TEXT_FORMAT, "old");
		events = [];
	}

	private function select(begin:Int, end:Int, text:String = "hello"):Void
	{
		textField.text = text;
		focus(textField);
		textField.setSelection(begin, end);
	}

	private function check(result:Bool, expected:Bool, text:String, clipboardText:String, events:Array<String>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, result, null, pos);
		Assert.equals(text, textField.text, null, pos);
		Assert.equals(clipboardText, this.clipboardText(), null, pos);
		Assert.same(events, this.events, null, null, pos);
	}

	public function test_commandsWithoutFocus():Void
	{
		if (isClipboardInUse()) return;
		focus(null);
		Assert.isFalse(application.copy());
		Assert.isFalse(application.cut());
		Assert.isFalse(application.paste());
		Assert.isFalse(application.clear());
		Assert.isFalse(application.selectAll());
		Assert.same([], events);
		Assert.equals("old", clipboardText());
	}

	#if !flash
	public function test_commandsWithoutActiveWindow():Void
	{
		select(1, 3);
		application.__activeWindow = null;
		Assert.isFalse(application.copy());
		Assert.isFalse(application.selectAll());
		check(application.clear(), false, "hello", "old", []);
	}
	#end

	public function test_commandsOfAnotherObject():Void
	{
		if (isClipboardInUse()) return;
		focus(sprite);
		Assert.isFalse(application.copy());
		Assert.isFalse(application.cut());
		Assert.isFalse(application.paste());
		Assert.isFalse(application.selectAll());
		Assert.same([
			"copy bubbles cancelable",
			"cut bubbles cancelable",
			"paste bubbles cancelable",
			"selectAll bubbles cancelable"
		], events);

		// There is no clear event, and still the answer is true
		events = [];
		Assert.isTrue(application.clear());
		Assert.same([], events);
		Assert.equals("old", clipboardText());
	}

	public function test_commandsCanceledByAnotherObject():Void
	{
		if (isClipboardInUse()) return;
		focus(sprite);

		// preventDefault() says that the listener has done it
		for (type in [Event.COPY, Event.CUT, Event.PASTE, Event.SELECT_ALL])
		{
			sprite.addEventListener(type, function(event:Event) event.preventDefault());
		}

		Assert.isTrue(application.copy());
		Assert.isTrue(application.cut());
		Assert.isTrue(application.paste());
		Assert.isTrue(application.selectAll());
	}

	public function test_copy():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		check(application.copy(), true, "hello", "el", []);
		select(3, 1);
		check(application.copy(), true, "hello", "el", []);
		select(2, 2);
		check(application.copy(), false, "hello", "old", []);
	}

	public function test_copyLeavesNothingElseOnTheClipboard():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		clipboard.setData(ClipboardFormats.HTML_FORMAT, "<b>x</b>");
		Assert.isTrue(application.copy());
		Assert.isFalse(clipboard.hasFormat(ClipboardFormats.HTML_FORMAT));
	}

	public function test_cut():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		check(application.cut(), true, "hlo", "el", ["change bubbles"]);
		Assert.equals(1, textField.selectionBeginIndex);
		Assert.equals(1, textField.selectionEndIndex);
		select(2, 2);
		check(application.cut(), false, "hello", "old", []);
	}

	public function test_paste():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		check(application.paste(), true, "holdlo", "old", ["textInput old cancelable", "change bubbles"]);
		Assert.equals(4, textField.selectionBeginIndex);
		Assert.equals(4, textField.selectionEndIndex);
		select(2, 2);
		check(application.paste(), true, "heoldllo", "old", ["textInput old cancelable", "change bubbles"]);
	}

	public function test_pasteWithoutText():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		clipboard.clear();
		check(application.paste(), false, "hello", null, []);
		clipboard.setData(ClipboardFormats.HTML_FORMAT, "<b>x</b>");
		Assert.isFalse(application.paste());
		Assert.equals("hello", textField.text);
		Assert.same([], events);
	}

	public function test_pasteOfEmptyText():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		clipboard.setData(ClipboardFormats.TEXT_FORMAT, "");
		check(application.paste(), true, "hlo", null, ["textInput  cancelable", "change bubbles"]);
	}

	public function test_pasteCanceled():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		var listener = function(event:TextEvent) event.preventDefault();
		textField.addEventListener(TextEvent.TEXT_INPUT, listener);
		check(application.paste(), true, "hello", "old", ["textInput old cancelable"]);
	}

	public function test_pasteInALimitedTextField():Void
	{
		if (isClipboardInUse()) return;
		textField.maxChars = 6;
		select(5, 5);
		check(application.paste(), true, "helloo", "old", ["textInput old cancelable", "change bubbles"]);

		textField.maxChars = 0;
		textField.restrict = "z";
		select(5, 5);
		check(application.paste(), true, "hello", "old", ["textInput old cancelable"]);

		textField.restrict = "lo";
		select(0, 5);
		check(application.paste(), true, "ol", "old", ["textInput old cancelable", "change bubbles"]);
	}

	public function test_pasteOfLines():Void
	{
		if (isClipboardInUse()) return;
		select(5, 5);
		clipboard.setData(ClipboardFormats.TEXT_FORMAT, "a\nb\r\nc");
		Assert.isTrue(application.paste());
		Assert.equals("helloabc", textField.text);
		Assert.same(["textInput abc cancelable", "change bubbles"], events);
	}

	public function test_pasteOfLinesIntoAMultilineTextField():Void
	{
		if (isClipboardInUse()) return;
		textField.multiline = true;
		select(5, 5);
		clipboard.setData(ClipboardFormats.TEXT_FORMAT, "a\nb\r\nc");
		Assert.isTrue(application.paste());
		Assert.equals("helloa|b|c", ~/\r\n|\r|\n/g.split(textField.text).join("|"));
	}

	public function test_clear():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		check(application.clear(), true, "hlo", "old", ["change bubbles"]);
		Assert.equals(1, textField.caretIndex);

		// Without a selection, it is the character after the caret
		select(2, 2);
		check(application.clear(), true, "helo", "old", ["change bubbles"]);
		Assert.equals(2, textField.caretIndex);
		select(4, 4);
		check(application.clear(), true, "hell", "old", ["change bubbles"]);
		select(5, 5);
		check(application.clear(), true, "hello", "old", []);
	}

	public function test_selectAll():Void
	{
		if (isClipboardInUse()) return;
		select(1, 3);
		check(application.selectAll(), true, "hello", "old", []);
		Assert.equals(0, textField.selectionBeginIndex);
		Assert.equals(5, textField.selectionEndIndex);
		Assert.equals(5, textField.caretIndex);
		select(0, 0, "");
		Assert.isTrue(application.selectAll());
	}

	public function test_commandsInADynamicTextField():Void
	{
		if (isClipboardInUse()) return;
		textField.type = TextFieldType.DYNAMIC;
		select(1, 3);
		check(application.cut(), false, "hello", "old", []);
		check(application.paste(), false, "hello", "old", []);
		check(application.clear(), false, "hello", "old", []);
		check(application.copy(), true, "hello", "el", []);
		check(application.selectAll(), true, "hello", "el", []);
		Assert.equals(5, textField.selectionEndIndex);
	}

	public function test_commandsInATextFieldThatIsNotSelectable():Void
	{
		if (isClipboardInUse()) return;
		textField.selectable = false;
		select(1, 3);
		check(application.selectAll(), false, "hello", "old", []);
		check(application.copy(), true, "hello", "el", []);
		check(application.cut(), true, "hlo", "el", ["change bubbles"]);
	}

	public function test_commandsInAPasswordField():Void
	{
		if (isClipboardInUse()) return;
		textField.displayAsPassword = true;
		select(1, 3);
		check(application.copy(), false, "hello", "old", []);
		check(application.cut(), false, "hello", "old", []);
		check(application.paste(), true, "holdlo", "old", ["textInput old cancelable", "change bubbles"]);
	}

	public function test_idleThreshold():Void
	{
		Assert.equals(300, application.idleThreshold);
		application.idleThreshold = 5;
		Assert.equals(5, application.idleThreshold);
		application.idleThreshold = 86400;
		Assert.equals(86400, application.idleThreshold);

		for (value in [4, 0, -1, 86401])
		{
			try
			{
				application.idleThreshold = value;
				Assert.fail("no error for " + value);
			}
			catch (e:ArgumentError)
			{
				Assert.equals(2004, e.errorID);
				Assert.equals("Error #2004: One of the parameters is invalid.", e.message);
			}
			Assert.equals(86400, application.idleThreshold);
		}
	}

	public function test_systemIdleMode():Void
	{
		Assert.equals(SystemIdleMode.NORMAL, application.systemIdleMode);
		application.systemIdleMode = SystemIdleMode.KEEP_AWAKE;
		Assert.equals(SystemIdleMode.KEEP_AWAKE, application.systemIdleMode);

		try
		{
			application.systemIdleMode = null;
			Assert.fail("no error");
		}
		catch (e:TypeError)
		{
			Assert.equals(2007, e.errorID);
			Assert.equals("Error #2007: Parameter idleMode must be non-null.", e.message);
		}
		Assert.equals(SystemIdleMode.KEEP_AWAKE, application.systemIdleMode);

		application.systemIdleMode = SystemIdleMode.NORMAL;
		Assert.equals(SystemIdleMode.NORMAL, application.systemIdleMode);
	}

	public function test_values():Void
	{
		Assert.isFalse(application.executeInBackground);
		application.executeInBackground = true;
		Assert.isTrue(application.executeInBackground);
		Assert.equals("", application.publisherID);
		Assert.isTrue(application.timeSinceLastUserInput >= 0);
	}

	#if (!flash && lime >= "8.4.0")
	public function test_newApplication():Void
	{
		var fresh = new NativeApplication();
		Assert.isFalse(fresh.executeInBackground);
		// Nobody has been away yet, so nobody comes back
		var types = [];
		fresh.addEventListener(Event.USER_PRESENT, function(event:Event) types.push(event.type));
		fresh.__updateUser(0, 1000);
		Assert.same([], types);
		if (fresh.__watchingUserSince != -1) lime.app.Application.current.onUpdate.remove(fresh.application_onUpdate);
	}

	public function test_timeSinceLastUserInput():Void
	{
		// AIR gives whole seconds
		var difference = lime.system.System.userIdleTime / 1000 - application.timeSinceLastUserInput;
		Assert.isTrue(difference >= -0.1 && difference < 1.1, "difference " + difference);
	}

	public function test_userEvents():Void
	{
		// AIR 32 with a threshold of 6 seconds, 34 seconds after the last input: userIdle after 6 seconds, not at once.
		// Then userPresent on the next input, and userIdle again after 6 more
		var types = [];
		var note = function(event:Event) types.push(event.toString());
		application.addEventListener(Event.USER_IDLE, note);
		application.addEventListener(Event.USER_PRESENT, note);
		application.idleThreshold = 6;
		var since = application.__watchingUserSince;
		application.__watchingUserSince = 1000;

		application.__updateUser(35000, 2000);
		application.__updateUser(39999, 6999);
		Assert.same([], types);
		application.__updateUser(40000, 7000);
		var idle = '[Event type="userIdle" bubbles=false cancelable=false eventPhase=2]';
		Assert.same([idle], types);
		application.__updateUser(6000, 13000);
		Assert.same([idle], types);
		application.__updateUser(5999, 13700);
		var present = '[Event type="userPresent" bubbles=false cancelable=false eventPhase=2]';
		Assert.same([idle, present], types);
		application.__updateUser(5999, 19000);
		Assert.same([idle, present], types);
		application.__updateUser(6000, 19700);
		Assert.same([idle, present, idle], types);
		application.__updateUser(0, 20000);

		application.__watchingUserSince = since;
		application.removeEventListener(Event.USER_IDLE, note);
		application.removeEventListener(Event.USER_PRESENT, note);
	}
	#end

	#if !flash
	public function test_applicationDescriptor():Void
	{
		// AIR gives the descriptor file. Here it comes from the metadata, and without an application there is none
		var previous = InternalLib.application;
		InternalLib.application = null;
		Assert.isNull(application.applicationDescriptor);

		var fake:openfl.display.Application = Type.createEmptyInstance(openfl.display.Application);
		fake.meta = ["packageName" => "org.openfl.test", "version" => "1.2.3", "file" => "Test", "name" => "A & <B>", "build" => "7"];
		InternalLib.application = fake;
		var descriptor:XML = application.applicationDescriptor;
		fake.meta = ["version" => "2"];
		var short:XML = application.applicationDescriptor;
		InternalLib.application = previous;

		Assert.equals("application", descriptor.localName());
		Assert.equals("http://ns.adobe.com/air/application/32.0", descriptor.namespace().uri);
		Assert.same(["id", "versionNumber", "filename", "name"], [for (child in descriptor.children()) child.localName()]);
		Assert.same(["org.openfl.test", "1.2.3", "Test", "A & <B>"], [for (child in descriptor.children()) child.toString()]);
		Assert.same(["versionNumber"], [for (child in short.children()) child.localName()]);
	}

	public function test_getDefaultApplication():Void
	{
		Assert.isFalse(NativeApplication.supportsDefaultApplication);
		Assert.isNull(application.getDefaultApplication("txt"));
	}
	#end

	// AIR throws error 2012 for each of these. OpenFL has always let a program create them, with nothing in them.
	public function test_newIcons():Void
	{
		for (create in [function():InteractiveIcon return new InteractiveIcon(), function() return new DockIcon(), function() return new SystemTrayIcon()])
		{
			#if flash
			try
			{
				create();
				Assert.fail("Nothing was thrown");
			}
			catch (error:ArgumentError)
			{
				Assert.equals(2012, error.errorID);
			}
			#else
			var icon = create();
			Assert.isFalse(icon == application.icon);
			Assert.equals(0, icon.width);
			Assert.equals(0, icon.height);
			#end
		}
	}

	public function test_InvokeEventReason():Void
	{
		Assert.equals("login", "" + InvokeEventReason.LOGIN);
		Assert.equals("notification", "" + InvokeEventReason.NOTIFICATION);
		Assert.equals("openUrl", "" + InvokeEventReason.OPEN_URL);
		Assert.equals("standard", "" + InvokeEventReason.STANDARD);
		#if !flash
		// The text of OpenFL 9.6 is still taken
		var reason:InvokeEventReason = "openURL";
		Assert.isTrue(reason == InvokeEventReason.OPEN_URL);
		#end
	}

	public function test_eventConstants():Void
	{
		Assert.equals("userIdle", Std.string(Event.USER_IDLE));
		Assert.equals("userPresent", Std.string(Event.USER_PRESENT));
	}
}
