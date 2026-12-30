package;

import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.Lib;
import utest.Assert;
import utest.Test;

/**
	What the mouse finds at a point. The answers are those of real clicks on the same objects in AIR 32, which a test
	cannot make there.
**/
@:access(openfl.display.DisplayObject)
class MouseTargetTest extends Test
{
	private var outer:Sprite;
	private var root:Sprite;

	private static function box(name:String, width:Int = 30, mouse:Bool = true):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		sprite.graphics.beginFill(0x0000FF);
		sprite.graphics.drawRect(0, 0, width, 16);
		sprite.mouseEnabled = mouse;
		return sprite;
	}

	// Takes no mouse, and nothing in it does
	private static function dead(name:String, width:Int = 30):Sprite
	{
		var sprite = box(name, width, false);
		sprite.mouseChildren = false;
		return sprite;
	}

	private static function shape(width:Int = 30):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0x00FF00);
		shape.graphics.drawRect(0, 0, width, 16);
		return shape;
	}

	private static function group(mouse:Bool, children:Bool, list:Array<DisplayObject>, name:String = "inner"):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		sprite.mouseEnabled = mouse;
		sprite.mouseChildren = children;
		for (child in list) sprite.addChild(child);
		return sprite;
	}

	private static function text(mouse:Bool):TextField
	{
		var textField = new TextField();
		textField.name = "text";
		textField.text = "wwww";
		textField.width = 30;
		textField.height = 16;
		textField.mouseEnabled = mouse;
		return textField;
	}

	private static function button(mouse:Bool, shown:Int = 30, hit:Int = 30):SimpleButton
	{
		return buttonWith(shape(hit), shown, mouse);
	}

	private static function buttonWith(hitTestState:DisplayObject, shown:Int = 5, mouse:Bool = true):SimpleButton
	{
		var state = shape(shown);
		var button = new SimpleButton(state, state, state, hitTestState);
		button.name = "button";
		button.mouseEnabled = mouse;
		return button;
	}

	private static function hidden(object:DisplayObject):DisplayObject
	{
		object.visible = false;
		return object;
	}

	private static function scrolled(object:DisplayObject):DisplayObject
	{
		object.scrollRect = new Rectangle(0, 0, 5, 16);
		return object;
	}

	// The object with a mask that leaves out the point
	private static function masked(object:DisplayObject):Array<DisplayObject>
	{
		var mask = box("mask", 5);
		object.mask = mask;
		return [object, mask];
	}

	private static function withArea(sprite:Sprite, area:Sprite):Sprite
	{
		sprite.hitArea = area;
		return sprite;
	}

	// The name of what a click at 10, 8 goes to
	private function getTarget(objects:Array<DisplayObject>, mouse:Bool, children:Bool):String
	{
		outer = group(mouse, children, objects, "outer");
		root = group(true, true, [box("behind"), outer], "root");

		#if flash
		return null;
		#else
		var stage:Stage = Lib.current.stage;
		root.__setStageReference(stage != null ? stage : Type.createEmptyInstance(Stage));
		root.__update(false, true);

		var stack:Array<DisplayObject> = [];
		root.__hitTest(10, 8, true, stack, true, root);
		if (stack.length == 0) return null;

		// the event goes through all that is around the target
		for (i in 1...stack.length) Assert.equals(stack[i - 1], cast stack[i].parent);
		Assert.equals(root, cast stack[0]);
		return stack[stack.length - 1].name;
		#end
	}

	// `target` is where a click goes, and `whole` where it goes if the sprite around has `mouseChildren` off
	private function check(target:String, whole:String, create:Void->Array<DisplayObject>, ?pos:haxe.PosInfos):Void
	{
		#if flash
		Assert.pass();
		#else
		Assert.equals(target, getTarget(create(), true, true), null, pos);
		Assert.equals(whole, getTarget(create(), true, false), "mouseChildren off: " + whole, pos);
		// if that sprite takes no mouse either, what is below it gets the click
		Assert.equals(target == "outer" ? "behind" : target, getTarget(create(), false, true), "mouseEnabled off", pos);
		Assert.equals("behind", getTarget(create(), false, false), "both off", pos);
		#end
	}

	public function test_mouseEnabled()
	{
		// What takes no mouse is like a shape: the sprite around it gets the click
		check("text", "outer", function() return [text(true)]);
		check("outer", "outer", function() return [text(false)]);
		check("button", "outer", function() return [button(true)]);
		check("outer", "outer", function() return [button(false)]);
		check("inner", "outer", function() return [box("inner")]);
		check("outer", "outer", function() return [box("inner", 30, false)]);
		check("outer", "outer", function() return [dead("inner")]);
		check("outer", "outer", function() return [shape()]);
	}

	public function test_mouseEnabledOfGroup()
	{
		check("outer", "outer", function() return [group(false, true, [text(false)])]);
		check("outer", "outer", function() return [group(false, false, [text(false)])]);
		check("outer", "outer", function() return [group(false, false, [box("leaf")])]);
		check("inner", "outer", function() return [group(true, false, [text(false)])]);
		check("inner", "outer", function() return [group(true, true, [text(false)])]);
		check("outer", "outer", function() return [group(false, true, [shape()])]);
		check("outer", "outer", function() return [group(false, false, [shape()])]);
		check("inner", "outer", function() return [group(true, true, [shape()])]);
	}

	public function test_mouseEnabledAboveOther()
	{
		// Beside it, an object that takes the mouse is found below one that does not
		check("under", "outer", function() return [box("under"), text(false)]);
		check("under", "outer", function() return [box("under"), button(false)]);
		check("under", "outer", function() return [box("under"), box("inner", 30, false)]);
		check("under", "outer", function() return [box("under"), dead("inner")]);
		check("under", "outer", function() return [box("under"), group(false, true, [text(false)])]);
		check("under", "outer", function() return [box("under"), group(false, true, [shape()])]);
		check("under", "outer", function() return [box("under"), withArea(box("inner"), dead("area", 5))]);
		check("under", "outer", function() return [box("under"), button(true, 30, 5)]);
	}

	public function test_hitArea()
	{
		// The hitArea counts for the sprite itself, and what it shows for what is around it
		var add = function(sprite:Sprite, area:Sprite):Array<DisplayObject> return [withArea(sprite, area), area];
		var hide = function(area:Sprite):Sprite return cast hidden(area);

		check("inner", "behind", function() return add(box("inner", 5), hide(box("area", 30, false))));
		check("inner", "behind", function() return add(box("inner", 5), hide(box("area"))));
		check("outer", "outer", function() return add(box("inner"), hide(box("area", 5))));
		check("behind", "behind", function() return add(box("inner", 5, false), hide(box("area"))));
		check("outer", "outer", function() return add(box("inner", 30, false), hide(box("area", 5))));
		check("behind", "behind", function() return add(dead("inner", 5), hide(box("area"))));

		// children are found as always
		check("kid", "outer", function() return add(group(true, true, [box("kid")]), hide(box("area", 5))));
		check("kid", "outer", function() return add(group(false, true, [box("kid")]), hide(box("area", 5))));
		check("outer", "outer", function() return add(group(true, false, [box("kid")]), hide(box("area", 5))));
		check("inner", "outer", function() return add(group(true, true, [dead("kid")]), hide(box("area"))));
		check("outer", "outer", function() return add(group(true, true, [dead("kid")]), hide(box("area", 5))));

		// an area that is shown
		check("area", "outer", function() return add(box("inner", 5), box("area")));
		check("inner", "outer", function() return add(box("inner", 5), box("area", 30, false)));
		check("inner", "outer", function()
		{
			var area = box("area");
			return [area, withArea(box("inner", 5), area)];
		});
		check("inner", "outer", function()
		{
			var sprite = box("inner");
			return [withArea(sprite, sprite)];
		});
		check("area", "outer", function()
		{
			var area = box("area");
			return [withArea(group(true, true, [area]), area)];
		});
		check("inner", "outer", function()
		{
			var area = box("area", 30, false);
			return [withArea(group(true, true, [area]), area)];
		});
		check("over", "outer", function()
		{
			var area = hide(box("area"));
			return [withArea(box("inner", 5), area), box("over"), area];
		});
		check("inner", "outer", function()
		{
			var area = hide(box("area"));
			return [box("under"), withArea(box("inner", 5), area), area];
		});

		// all that the area shows counts, and only that
		check("inner", "behind", function() return add(box("inner", 5), hide(group(true, true, [text(false)]))));
		check("inner", "behind", function() return add(box("inner", 5), hide(group(false, false, [box("leaf")]))));
		check("behind", "behind", function() return add(box("inner", 5), cast scrolled(hide(box("area")))));
		check("behind", "behind", function()
		{
			var area = hide(box("area"));
			return [cast withArea(box("inner", 5), area)].concat(masked(area));
		});
		check("inner", "behind", function()
		{
			var area = box("area");
			return [withArea(box("inner", 5), area), hidden(group(true, true, [area]))];
		});
	}

	public function test_hitAreaNotOnStage()
	{
		check("behind", "behind", function() return [withArea(box("inner", 5), box("area"))]);
		check("behind", "behind", function() return [withArea(box("inner", 5), box("area", 30, false))]);
		check("outer", "outer", function() return [withArea(box("inner"), box("area"))]);
		check("kid", "outer", function() return [withArea(group(true, true, [box("kid")]), box("area"))]);
	}

	public function test_notShown()
	{
		var add = function(sprite:DisplayObject):Array<DisplayObject>
		{
			var area = hidden(box("area", 30, false));
			cast(sprite, Sprite).hitArea = cast area;
			return [sprite, area];
		};

		check("behind", "behind", function() return [hidden(box("inner"))]);
		check("behind", "behind", function() return [hidden(box("inner", 30, false))]);
		check("behind", "behind", function() return [hidden(button(true))]);
		check("behind", "behind", function() return add(hidden(box("inner"))));
		check("behind", "behind", function() return masked(box("inner")));
		check("behind", "behind", function() return masked(box("inner", 30, false)));
		check("behind", "behind", function() return masked(button(true)));
		check("behind", "behind", function() return masked(text(true)));
		check("behind", "behind", function()
		{
			var objects = add(box("inner"));
			return objects.concat([masked(objects[0])[1]]);
		});
		check("behind", "behind", function() return [scrolled(box("inner"))]);
		check("behind", "behind", function() return [scrolled(button(true))]);
		check("behind", "behind", function() return [scrolled(text(true))]);
		check("behind", "behind", function() return [scrolled(text(false))]);
		check("behind", "behind", function() return add(scrolled(box("inner"))));

		// a mask itself is not found
		check("outer", "outer", function()
		{
			var object = shape();
			var mask = box("mask");
			object.mask = mask;
			return [object, mask];
		});
	}

	public function test_hitTestState()
	{
		check("behind", "behind", function() return [button(false, 5, 30)]);
		check("outer", "outer", function() return [button(false, 30, 5)]);
		check("outer", "outer", function() return [button(true, 30, 5)]);
		check("button", "behind", function() return [button(true, 5, 30)]);
		check("button", "behind", function() return [buttonWith(group(false, false, [box("leaf")]))]);
		check("button", "behind", function() return [buttonWith(text(false))]);
		check("button", "behind", function() return [buttonWith(hidden(box("hit")))]);
		check("outer", "outer", function() return [buttonWith(null, 30)]);
	}

	#if !flash
	@:access(openfl.display.Stage)
	public function test_dropTarget()
	{
		// What is dragged does not hide what is below it
		var dragged = box("dragged");
		var under = box("under");
		var stage = Type.createEmptyInstance(Stage);
		stage.__children = [];
		stage.mouseChildren = true;
		stage.mouseEnabled = true;
		stage.__visible = true;
		var root = group(true, true, [under, group(true, true, [dragged], "other")], "root");
		stage.__children.push(root);
		root.__update(false, true);

		Assert.equals("under", stage.__getDropTarget(dragged, 10, 8, dragged).name);
		Assert.isTrue(dragged.visible);
		Assert.isTrue(dragged.mouseEnabled);
	}
	#end
}
