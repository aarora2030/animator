//// Animator -- an application for program-generated drawings.

import builtins
import data.{type Library}
import drawing
import editor
import errors
import gleam/int
import gleam/list
import gleam/result
import render
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import parser
import shape.{type Path}

/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
pub const public_url = "https://aarora2030.github.io/animator/"

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = False

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url =
  "https://drive.google.com/file/d/1wErOBIP5a4loZPETzDgPHFWsCa_VD_5G/view?usp=sharing"

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = False

const default_code = "fn draw(shape_slider: Int) -> List(Path) {\n  [Path(Line(Point(0, 0), Point(100, 100)), 0, 10, 2)]\n}\n"

const shape_slider_default = 10
const speed_slider_default = 50
const speed_slider_min = -100
const speed_slider_max = 100

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    library: Library,
    // The code in the editor.
    source: String,
    // Whether the code editor is shown.
    code_open: Bool,
    shape_slider: Int,
    speed_slider: Int,
    paused: Bool,
    output: String,
  )
}

pub type Msg {
  SetCode(String)
  SetShapeSlider(String)
  SetSpeedSlider(String)
  SelectDrawing(String)
  ToggleCode
  ResetAnim
  PlayAnim
  PauseAnim
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  let library = data.load()
  let source = data.source_of(library, library.current)
  #(
    Model(
      library: library,
      source: source,
      code_open: True,
      shape_slider: shape_slider_default,
      speed_slider: speed_slider_default,
      paused: False,
      output: "",
    ),
    effect.batch([
      editor.mount(source, SetCode),
      effect.from(fn(dispatch) { dispatch(SetCode(source)) }),
      effect.from(fn(_) { render.set_speed(speed_rate(speed_slider_default)) }),
    ]),
  )
}

// Parse and evaluate a draw function at the given shape-slider value, returning
// the rendered paths on success, or a human-readable message on failure.
fn run_source(shape_slider: Int, source: String) -> Result(List(Path), String) {
  case parser.parse_program(source, builtins.global_frame()) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      |> result.map_error(errors.error_message)
  }
}

fn to_render_paths(paths: List(Path)) -> List(render.RenderPath) {
  list.map(paths, render.render_path)
}

fn sync_drawing(paths: List(Path)) -> Effect(Msg) {
  effect.from(fn(_) { render.set_drawing(to_render_paths(paths)) })
}

fn speed_rate(slider: Int) -> Float {
  int.to_float(slider) /. 50.0
}

fn apply_speed(slider: Int) -> Effect(Msg) {
  effect.from(fn(_) { render.set_speed(speed_rate(slider)) })
}

fn clamp_slider(value: Int, low: Int, high: Int) -> Int {
  case value < low {
    True -> low
    False ->
      case value > high {
        True -> high
        False -> value
      }
  }
}

fn parse_int(raw: String, default: Int) -> Int {
  case int.parse(raw) {
    Ok(n) -> n
    Error(_) -> default
  }
}

fn persist_and_evaluate(model: Model, source: String) -> #(
  Model,
  Effect(Msg),
) {
  let library = data.with_source(model.library, model.library.current, source)
  data.save(library)
  let model = Model(..model, library:, source:, output: "")
  case run_source(model.shape_slider, source) {
    Ok(paths) -> #(model, sync_drawing(paths))
    Error(msg) -> #(
      Model(..model, output: msg),
      sync_drawing([]),
    )
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())

    SetShapeSlider(raw) -> {
      let shape = clamp_slider(parse_int(raw, model.shape_slider), 0, 100)
      let model = Model(..model, shape_slider: shape)
      persist_and_evaluate(model, model.source)
    }

    SetSpeedSlider(raw) -> {
      let speed =
        clamp_slider(parse_int(raw, model.speed_slider), speed_slider_min, speed_slider_max)
      let fx = case model.paused {
        True -> effect.none()
        False -> apply_speed(speed)
      }
      #(Model(..model, speed_slider: speed), fx)
    }

    PauseAnim -> #(
      Model(..model, paused: True),
      effect.from(fn(_) { render.set_speed(0.0) }),
    )

    ResetAnim -> #(
      Model(..model, paused: False),
      effect.batch([
        effect.from(fn(_) { render.reset_clock() }),
        apply_speed(model.speed_slider),
      ]),
    )

    PlayAnim -> #(
      Model(..model, paused: False),
      effect.from(fn(_) { render.play_or_restart(speed_rate(model.speed_slider)) }),
    )

    SetCode(text) -> persist_and_evaluate(model, text)

    SelectDrawing(name) ->
      case name {
        "" -> create_drawing(model)
        _ -> open_drawing(model, name)
      }
  }
}

fn create_drawing(model: Model) -> #(Model, Effect(Msg)) {
  let name = data.prompt_drawing_name()
  case name {
    "" -> #(model, effect.none())
    _ -> {
      let library =
        model.library
        |> data.with_source(model.library.current, model.source)
        |> data.add_drawing(name, default_code)
      data.save(library)
      let source = default_code
      #(
        Model(..model, library:, source:, output: ""),
        effect.batch([
          editor.mount(source, SetCode),
          effect.from(fn(dispatch) { dispatch(SetCode(source)) }),
        ]),
      )
    }
  }
}

fn open_drawing(model: Model, name: String) -> #(Model, Effect(Msg)) {
  let library =
    model.library
    |> data.with_source(model.library.current, model.source)
    |> data.with_current(name)
  data.save(library)
  let source = data.source_of(library, name)
  #(
    Model(..model, library:, source:, output: ""),
    effect.batch([
      editor.mount(source, SetCode),
      effect.from(fn(dispatch) { dispatch(SetCode(source)) }),
    ]),
  )
}

// ── View ──────────────────────────────────────────────────────────────────

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [
      editor.view_panel(ToggleCode),
    ]),
    view_anim(model),
  ])
}

fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("canvas-area")], [
    view_reveal_code(model),
    view_controls(model),
    view_output(model),
    html.div([attr.class("canvas-stage")], [
      html.canvas([
        attr.id("animation-canvas"),
        attr.class("canvas"),
      ]),
    ]),
  ])
}

fn view_controls(model: Model) -> Element(Msg) {
  html.div([attr.class("anim-controls")], [
    html.select(
      [
        attr.attribute("data-test-id", "drawing-select"),
        event.on_change(SelectDrawing),
      ],
      list.append(
        [
          html.option([attr.value("")], "New drawing…"),
        ],
        list.map(model.library.drawings, fn(d) {
          let #(name, _) = d
          html.option(
            [
              attr.value(name),
              attr.selected(name == model.library.current),
            ],
            name,
          )
        }),
      ),
    ),
    html.button(
      [
        attr.type_("button"),
        attr.class("transport-btn"),
        attr.title("Restart from beginning"),
        event.on_click(ResetAnim),
      ],
      [html.text("↺")],
    ),
    html.button(
      [
        attr.type_("button"),
        attr.class("transport-btn"),
        attr.title("Play"),
        event.on_click(PlayAnim),
      ],
      [html.text("▶")],
    ),
    html.button(
      [
        attr.type_("button"),
        attr.class("transport-btn"),
        attr.title("Pause"),
        event.on_click(PauseAnim),
      ],
      [html.text("⏸")],
    ),
    html.label([attr.class("slider-field")], [
      html.span([attr.class("slider-label")], [
        html.text("Shape: " <> int.to_string(model.shape_slider)),
      ]),
      html.input([
        attr.type_("range"),
        attr.attribute("data-test-id", "shape-slider"),
        attr.min("0"),
        attr.max("100"),
        attr.value(int.to_string(model.shape_slider)),
        event.on_input(SetShapeSlider),
      ]),
    ]),
    html.label([attr.class("slider-field")], [
      html.span([attr.class("slider-label")], [
        html.text("Speed: " <> int.to_string(model.speed_slider)),
      ]),
      html.input([
        attr.type_("range"),
        attr.attribute("data-test-id", "speed-slider"),
        attr.min(int.to_string(speed_slider_min)),
        attr.max(int.to_string(speed_slider_max)),
        attr.value(int.to_string(model.speed_slider)),
        event.on_input(SetSpeedSlider),
      ]),
    ]),
  ])
}

fn view_output(model: Model) -> Element(Msg) {
  case model.output {
    "" -> element.none()
    msg -> html.pre([attr.class("output")], [html.text(msg)])
  }
}

fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn reveal-code"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}