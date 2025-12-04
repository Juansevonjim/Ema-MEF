// -------------------- EditorAnimacion.pde --------------------
// Editor visual por nodo: 15 servos x 20 frames, nombres editables,
// slider por celda, guarda todo en nodo.animationData (JSON).
// --------------------------------------------------------------

class EditorAnimacion {
  Node nodo; // nodo del MEF
  int rows = 15;     // servos
  int cols = 20;     // frames
  float cellSize = 34;
  float offsetX = 140;
  float offsetY = 92;

  // slider UI
  float sliderX, sliderY, sliderW, sliderH;
  boolean mostrandoSlider = false;
  int servoSeleccionado = -1;
  int frameSeleccionado = -1;
  float sliderValor = 90;
  boolean arrastrandoSlider = false;

  // editar nombres
  boolean editandoNombre = false;
  int servoEditando = -1;
  String textoTemporal = "";

  // datos
  int[][] valores;
  String[] nombresServos;

  EditorAnimacion(Node nodo) {
    this.nodo = nodo;
    valores = new int[rows][cols];
    nombresServos = new String[rows];

    // init
    for (int i = 0; i < rows; i++) {
      nombresServos[i] = "Servo " + (i+1);
      for (int j = 0; j < cols; j++) valores[i][j] = -1; // -1 = vacío
    }

    // slider posiciones (relative a canvas)
    sliderX = width - 270;
    sliderY = 160;
    sliderW = 240;
    sliderH = 18;

    // cargar datos si el nodo tiene JSON en animationData
    cargarDesdeJSON();
  }

  // ---------- dibujo ----------
  void display() {
    background(240);
    
    // Logo EPM arriba a la derecha - ÚNICA MODIFICACIÓN
    if (logoEPM != null) {
      float logoW = 100;
      float logoH = logoW * logoEPM.height / logoEPM.width;
      image(logoEPM, width - logoW - 20, 15, logoW, logoH);
    }
    
    fill(30);
    textAlign(LEFT, TOP);
    textSize(20);
    text("Editor de Animación — Nodo: " + nodo.id, 28, 18);
    textSize(12);
    fill(90);
    text("Haz clic en un cuadrito para editar ángulo (0-180). Haz clic en nombre para renombrar.", 28, 46);

    // grid (rows x cols)
    for (int i = 0; i < rows; i++) {
      // nombre servo
      float nameX = 20;
      float nameY = offsetY + i * cellSize;
      textAlign(LEFT, CENTER);
      if (editandoNombre && servoEditando == i) {
        // campo editable
        fill(255);
        stroke(150);
        rect(nameX - 6, nameY + 4, 110, cellSize - 8, 6);
        noStroke();
        fill(0);
        String drawText = textoTemporal;
        if ((millis() / 500) % 2 == 0) drawText += "|";
        text(drawText, nameX, nameY + cellSize/2 - 1);
      } else {
        noStroke();
        fill(0);
        text(nombresServos[i], nameX, nameY + cellSize/2 - 1);
      }

      // celdas
      for (int j = 0; j < cols; j++) {
        float x = offsetX + j * cellSize;
        float y = offsetY + i * cellSize;

        // highlight si seleccionado
        if (i == servoSeleccionado && j == frameSeleccionado && mostrandoSlider) {
          stroke(0, 140, 255);
          strokeWeight(2);
        } else {
          stroke(160);
          strokeWeight(1);
        }

        // fondo
        fill(255);
        rect(x, y, cellSize - 2, cellSize - 2, 6);

        int v = valores[i][j];
        if (v >= 0) {
          noStroke();
          fill(0, 140, 255, 220);
          rect(x, y, cellSize - 2, cellSize - 2, 6);
          fill(255);
          textAlign(CENTER, CENTER);
          textSize(12);
          text(v, x + (cellSize-2)/2, y + (cellSize-2)/2 - 1);
        }
      }
    }

    // slider panel
    if (mostrandoSlider && servoSeleccionado >= 0 && frameSeleccionado >= 0) {
      drawSliderPanel();
    }

    // botón volver (guardar)
    float bx = width - 150;
    float by = height - 60;
    noStroke();
    fill(220, 80, 80);
    rect(bx, by, 120, 36, 8);
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(13);
    text("← Volver (Guardar)", bx + 60, by + 18);
  }

  void drawSliderPanel() {
    float px = sliderX;
    float py = sliderY - 24;
    fill(0);
    textAlign(LEFT);
    textSize(13);
    text("Servo: " + nombresServos[servoSeleccionado] + "  —  Frame: " + (frameSeleccionado+1), px, py);

    // barra base
    stroke(140);
    fill(235);
    rect(sliderX, sliderY, sliderW, sliderH, 6);

    // barra rellena
    float pos = map(sliderValor, 0, 180, sliderX, sliderX + sliderW);
    noStroke();
    fill(0, 150, 255);
    rect(sliderX, sliderY, pos - sliderX, sliderH, 6);

    // knob
    fill(255);
    stroke(100);
    ellipse(pos, sliderY + sliderH/2, 14, 14);

    // valor numérico
    noStroke();
    fill(0);
    text("Ángulo: " + int(sliderValor) + "°", sliderX, sliderY + sliderH + 12);
  }

  // ---------- eventos ----------
  void mousePressed() {
    // botón volver
    float bx = width - 150;
    float by = height - 60;
    if (mouseX > bx && mouseX < bx + 120 && mouseY > by && mouseY < by + 36) {
      guardarDatos();
      // cerrar editor
      currentScreen = "diagram";
      currentEditingNode = null;
      editorActual = null;
      return;
    }

    // click en nombre (iniciar edición)
    for (int i = 0; i < rows; i++) {
      float nameX = 20;
      float nameY = offsetY + i * cellSize;
      if (mouseX > nameX - 6 && mouseX < nameX + 110 && mouseY > nameY && mouseY < nameY + cellSize) {
        editandoNombre = true;
        servoEditando = i;
        textoTemporal = nombresServos[i];
        return;
      }
    }

    // click en celda -> abrir slider
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        float x = offsetX + j * cellSize;
        float y = offsetY + i * cellSize;
        if (mouseX > x && mouseX < x + cellSize - 2 && mouseY > y && mouseY < y + cellSize - 2) {
          servoSeleccionado = i;
          frameSeleccionado = j;
          mostrandoSlider = true;
          // valor inicial del slider
          sliderValor = (valores[i][j] >= 0) ? valores[i][j] : 90;
          // si clic dentro de la barra del slider, comienza arrastre
          if (mouseX > sliderX && mouseX < sliderX + sliderW && mouseY > sliderY && mouseY < sliderY + sliderH) {
            arrastrandoSlider = true;
            actualizarSlider(mouseX);
          }
          return;
        }
      }
    }

    // clic en la propia barra del slider (si visible)
    if (mostrandoSlider && mouseX > sliderX && mouseX < sliderX + sliderW && mouseY > sliderY && mouseY < sliderY + sliderH) {
      arrastrandoSlider = true;
      actualizarSlider(mouseX);
    }
  }

  void mouseDragged() {
    if (arrastrandoSlider) {
      actualizarSlider(mouseX);
    }
  }

  void mouseReleased() {
    if (arrastrandoSlider) {
      arrastrandoSlider = false;
      if (servoSeleccionado >= 0 && frameSeleccionado >= 0) {
        valores[servoSeleccionado][frameSeleccionado] = int(sliderValor + 0.5);
      }
    }
  }

  void keyPressed() {
    if (editandoNombre) {
      if (key == ENTER || key == RETURN) {
        nombresServos[servoEditando] = textoTemporal.trim().length() > 0 ? textoTemporal.trim() : nombresServos[servoEditando];
        editandoNombre = false;
        servoEditando = -1;
        textoTemporal = "";
        return;
      } else if (key == BACKSPACE) {
        if (textoTemporal.length() > 0) textoTemporal = textoTemporal.substring(0, textoTemporal.length()-1);
        return;
      } else if (key != CODED) {
        textoTemporal += key;
        return;
      }
    }

    // ESC (escape) cierra y guarda desde editor, si no editando nombre
    if (!editandoNombre && (key == ESC || key == 27)) {
      guardarDatos();
      currentScreen = "diagram";
      currentEditingNode = null;
      editorActual = null;
    }
  }

  // ---------- util ----------
  void actualizarSlider(float mx) {
    sliderValor = map(mx, sliderX, sliderX + sliderW, 0, 180);
    sliderValor = constrain(sliderValor, 0, 180);
  }

void guardarDatos() {
  if (nodo == null) {
    println("⚠️ EditorAnimacion: nodo nulo al guardar (se cancela guardado)");
    return;
  }

  JSONObject json = new JSONObject();
  JSONArray arrNombres = new JSONArray();
  JSONArray arrGrid = new JSONArray();

  for (int i = 0; i < rows; i++) {
    arrNombres.append(nombresServos[i]);
    JSONArray fila = new JSONArray();
    for (int j = 0; j < cols; j++) fila.append(valores[i][j]);
    arrGrid.append(fila);
  }

  json.setJSONArray("nombres", arrNombres);
  json.setJSONArray("valores", arrGrid);
  json.setString("nodo_id", nodo.id);
  nodo.animationData = json.toString();

  println("✅ EditorAnimacion: guardado en nodo.animationData (" + nodo.id + ")");
}


  void cargarDesdeJSON() {
    if (nodo == null || nodo.animationData == null) return;
    String s = nodo.animationData.trim();
    if (s.length() == 0) return;
    try {
      JSONObject json = parseJSONObject(s);
      if (json == null) return;
      if (json.hasKey("nombres")) {
        JSONArray arrNombres = json.getJSONArray("nombres");
        for (int i = 0; i < min(rows, arrNombres.size()); i++) {
          nombresServos[i] = arrNombres.getString(i);
        }
      }
      if (json.hasKey("valores")) {
        JSONArray arrGrid = json.getJSONArray("valores");
        for (int i = 0; i < min(rows, arrGrid.size()); i++) {
          JSONArray fila = arrGrid.getJSONArray(i);
          for (int j = 0; j < min(cols, fila.size()); j++) {
            valores[i][j] = fila.getInt(j);
          }
        }
      }
      println("EditorAnimacion: datos cargados para nodo " + nodo.id);
    } catch (Exception e) {
      println("⚠️ Error cargarDesdeJSON nodo " + nodo.id + ": " + e.getMessage());
    }
  }
}
