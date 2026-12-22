package openfl.events;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
/**
	The NativeApplication object of an AIR application dispatches a
	`browserInvoke` event when a SWF file in a browser starts the application,
	with the browser invocation API of AIR.

	_OpenFL target support:_ Except when targeting AIR, there is no such API, and
	the event is never dispatched.

	@see `openfl.desktop.NativeApplication`
**/
class BrowserInvokeEvent extends Event
{
	/**
		The `BrowserInvokeEvent.BROWSER_INVOKE` constant defines the value of the
		`type` property of a BrowserInvokeEvent object.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `arguments` | The arguments the SWF file in the browser passed. |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The NativeApplication object. |
		| `isHTTPS` | Whether the web page uses the https scheme. |
		| `isUserEvent` | Whether something the user did, such as a click, led to the event. |
		| `sandboxType` | The security sandbox of the SWF file, one of the constants of the Security class. |
		| `securityDomain` | The security domain of the SWF file, such as `"www.example.com"`. |
		| `target` | The NativeApplication object. |
	**/
	public static inline var BROWSER_INVOKE:EventType<BrowserInvokeEvent> = "browserInvoke";

	/**
		The arguments the SWF file in the browser passed to the application.
	**/
	public var arguments(default, null):Array<Dynamic>;

	/**
		Whether the web page uses the https scheme.
	**/
	public var isHTTPS(default, null):Bool;

	/**
		Whether something the user did, such as a click, led to the event. In AIR
		this is always `true`.
	**/
	public var isUserEvent(default, null):Bool;

	/**
		The security sandbox of the SWF file in the browser, one of the constants
		of the Security class.
	**/
	public var sandboxType(default, null):String;

	/**
		The security domain of the SWF file in the browser, such as
		`"www.example.com"`.
	**/
	public var securityDomain(default, null):String;

	/**
		Creates a BrowserInvokeEvent object.

		@param type           The type of the event:
							  `BrowserInvokeEvent.BROWSER_INVOKE`.
		@param bubbles        Whether the event bubbles.
		@param cancelable     Whether the event can be canceled.
		@param arguments      The arguments of the application.
		@param sandboxType    The security sandbox of the SWF file.
		@param securityDomain The security domain of the SWF file.
		@param isHTTPS        Whether the web page uses the https scheme.
		@param isUserEvent    Whether something the user did led to the event.
	**/
	public function new(type:String, bubbles:Bool, cancelable:Bool, arguments:Array<Dynamic>, sandboxType:String, securityDomain:String, isHTTPS:Bool,
			isUserEvent:Bool)
	{
		super(type, bubbles, cancelable);

		this.arguments = arguments;
		this.sandboxType = sandboxType;
		this.securityDomain = securityDomain;
		this.isHTTPS = isHTTPS;
		this.isUserEvent = isUserEvent;
	}

	public override function clone():BrowserInvokeEvent
	{
		var event = new BrowserInvokeEvent(type, bubbles, cancelable, arguments, sandboxType, securityDomain, isHTTPS, isUserEvent);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}
}
#else
#if air
typedef BrowserInvokeEvent = flash.events.BrowserInvokeEvent;
#end
#end
