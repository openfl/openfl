package;

#if (js && html5)
import js.Browser;
import js.html.Element;
import openfl.display.DisplayObject;
import openfl.display.DOMRenderer;
import openfl.display._internal.DOMTextField;
import openfl.text.TextField;
import utest.Assert;
import utest.Test;

/**
	What the DOM renderer makes of a text field
**/
@:access(openfl.display.DisplayObject)
@:access(openfl.display.DOMRenderer)
@:access(openfl.text.TextField)
class TextFieldDOMTest extends Test
{
	private var renderer:DOMRenderer;
	private var supportDOM:Bool;
	private var textField:TextField;

	private function setup():Void
	{
		supportDOM = DisplayObject.__supportDOM;
		renderer = new DOMRenderer(cast Browser.document.createDivElement());
		textField = new TextField();
		TestStage.create().addChild(textField);
	}

	private function teardown():Void
	{
		DOMTextField.clear(textField, renderer);
		var stage = textField.stage;
		stage.removeChild(textField);
		TestStage.dispose(stage);
		// The other tests do not draw with this renderer
		DisplayObject.__supportDOM = supportDOM;
	}

	private function render(htmlText:String):Element
	{
		textField.htmlText = htmlText;
		textField.__dirty = true;
		textField.__renderable = true;
		DOMTextField.render(textField, renderer);
		return textField.__div.querySelector("a");
	}

	// The browser would open the address of an event
	public function test_link()
	{
		var anchor = render('a <a href="event:some text">link</a>');
		Assert.notNull(anchor);
		Assert.equals("link", anchor.textContent);
		Assert.isFalse(anchor.hasAttribute("href"));
		Assert.isFalse(anchor.hasAttribute("target"));
		Assert.equals("pointer", anchor.style.cursor);
		Assert.isTrue(anchor.style.textDecoration.indexOf("underline") > -1);

		anchor = render('a <a href="https://www.openfl.org/">link</a>');
		Assert.equals("https://www.openfl.org/", anchor.getAttribute("href"));
	}
}
#end
