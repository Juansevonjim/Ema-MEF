// --------------------------------------------------------------
// MEF.pde - Versión EPM con validaciones completas
// --------------------------------------------------------------

Diagram diagram;
Button addNodeBtn, connectBtn, exportBtn, importBtn;
boolean connectMode = false;
EditorAnimacion editorActual = null;

int lastClickTime = 0;
Node lastClicked = null;
String currentScreen = "diagram";
Node currentEditingNode = null;
String animationText = "";
boolean cambiosSinGuardar = false;

// Colores corporativos EPM
color EPM_VERDE_CITRICO = color(122, 193, 67);
color EPM_VERDE_BOSQUE = color(0, 139, 69);
color EPM_GRIS = color(114, 114, 113);
color EPM_VERDE_CLARO = color(160, 210, 100);

PImage logoEPM;

// --------------------------------------------------------------
void setup() {
  size(1100, 650);
  textFont(createFont("Arial", 16));
  
  try {
    logoEPM = loadImage("logo_epm.png");
  } catch (Exception e) {
    println("⚠️ No se encontró logo_epm.png en carpeta data/");
    logoEPM = null;
  }
  
  diagram = new Diagram();
  diagram.addNode(new Node("inicio", 150, height/2, "inicio"));
  diagram.addNode(new Node("final", 950, height/2, "final"));
  
  addNodeBtn = new Button(20, 20, 140, 35, "Añadir estado");
  connectBtn = new Button(180, 20, 140, 35, "Conectar");
  exportBtn = new Button(340, 20, 140, 35, "Exportar JSON");
  importBtn = new Button(500, 20, 140, 35, "Importar JSON");
}

// --------------------------------------------------------------
void draw() {
  background(245);
  
  if (currentScreen.equals("diagram")) {
    drawDiagram();
  } else if (currentScreen.equals("editor")) {
    drawEditor();
  }
}

// --------------------------------------------------------------
void drawDiagram() {
  if (logoEPM != null) {
    float logoW = 100;
    float logoH = logoW * logoEPM.height / logoEPM.width;
    image(logoEPM, width - logoW - 20, 15, logoW, logoH);
  } else {
    fill(EPM_VERDE_BOSQUE);
    textSize(24);
    textAlign(RIGHT);
    text("EPM", width - 30, 40);
  }
  
  textAlign(LEFT);
  textSize(22);
  fill(50);
  text("Máquina de Estados Finito", width/2 - 180, 70);

  for (Node n : diagram.nodes) n.update();
  diagram.display();

  addNodeBtn.display();
  connectBtn.display(connectMode);
  exportBtn.display();
  importBtn.display();

  if (connectMode && diagram.connectStart != null) {
    stroke(EPM_VERDE_CITRICO);
    strokeWeight(3);
    line(diagram.connectStart.pos.x, diagram.connectStart.pos.y, mouseX, mouseY);
  }
  
  if (cambiosSinGuardar) {
    fill(255, 100, 0);
    textSize(12);
    textAlign(RIGHT);
    text("● Cambios sin guardar", width - 20, height - 20);
    textAlign(LEFT);
  }
}

// --------------------------------------------------------------
void drawEditor() {
  if (currentEditingNode == null) return;
  if (editorActual == null) editorActual = new EditorAnimacion(currentEditingNode);
  editorActual.display();
}

void mouseDragged() {
  if (currentScreen.equals("editor")) {
    if (editorActual != null) editorActual.mouseDragged();
    return;
  }
}

// --------------------------------------------------------------
void mousePressed() {
  if (currentScreen.equals("editor")) {
    if (editorActual != null) editorActual.mousePressed();
    return;
  }

  if (!connectMode) {
    int currentTime = millis();
    for (Node n : diagram.nodes) {
      if (n.over()) {
        if (lastClicked == n && currentTime - lastClickTime < 300) {
          if (keyPressed && key == CODED && keyCode == ALT) {
            n.iniciarEdicionNombre();
            return;
          } else {
            openAnimationEditor(n);
          }
          lastClicked = null;
          return;
        }
        lastClicked = n;
        lastClickTime = currentTime;
        break;
      }
    }
  }

  if (addNodeBtn.over()) {
    diagram.addNodeRandom();
    return;
  }
  if (connectBtn.over()) {
    connectMode = !connectMode;
    diagram.connectStart = null;
    return;
  }
  if (exportBtn.over()) {
    diagram.exportJSON("automata.json");
    return;
  }
  if (importBtn.over()) {
    diagram.importJSON("automata.json");
    return;
  }

  diagram.handleMousePressed();
}

// --------------------------------------------------------------
void keyPressed() {
  if (currentScreen.equals("editor")) {
    if (editorActual != null) editorActual.keyPressed();
    if (key == ESC) {
      key = 0;
      currentScreen = "diagram";
      return;
    }
    return;
  }
  
  for (Node n : diagram.nodes) {
    if (n.editandoNombre) {
      if (key == ENTER || key == RETURN) {
        n.finalizarEdicionNombre();
        cambiosSinGuardar = true;
        return;
      } else if (key == ESC) {
        n.cancelarEdicionNombre();
        return;
      } else if (key == BACKSPACE) {
        if (n.nombreTemporal.length() > 0) {
          n.nombreTemporal = n.nombreTemporal.substring(0, n.nombreTemporal.length()-1);
        }
        return;
      } else if (key >= 32 && key <= 126 && n.nombreTemporal.length() < 15) {
        n.nombreTemporal += key;
        return;
      }
    }
  }

  if (key == DELETE || key == BACKSPACE) {
    diagram.deleteSelected();
    cambiosSinGuardar = true;
  }
  if (key == ESC) {
    connectMode = false;
    key = 0;
  }
}

void mouseReleased() {
  if (currentScreen.equals("editor")) {
    if (editorActual != null) editorActual.mouseReleased();
    return;
  }
  diagram.handleMouseReleased();
}

// --------------------------------------------------------------
void openAnimationEditor(Node n) {
  currentEditingNode = n;
  editorActual = new EditorAnimacion(n);
  currentScreen = "editor";
}

// --------------------------------------------------------------
void exit() {
  if (cambiosSinGuardar) {
    println("⚠️ ADVERTENCIA: Hay cambios sin guardar. Guardando antes de cerrar...");
    diagram.exportJSON("automata_autosave.json");
  }
  super.exit();
}

// --------------------------------------------------------------
// CLASE DIAGRAM
// --------------------------------------------------------------
class Diagram {
  ArrayList<Node> nodes = new ArrayList<Node>();
  ArrayList<Edge> edges = new ArrayList<Edge>();
  Node selectedNode = null;
  Node connectStart = null;
  int nodeCounter = 0;
  String mensajeError = "";
  int tiempoMensaje = 0;
  
  final int MAX_NODOS = 100;

  String nextNodeId() {
    nodeCounter++;
    return "S" + nodeCounter;
  }
  
  void addNodeRandom() {
    if (nodes.size() >= MAX_NODOS) {
      mostrarMensaje("⚠️ Límite máximo alcanzado: " + MAX_NODOS + " estados", color(255, 100, 0));
      return;
    }
    
    boolean posicionValida = false;
    float x = 0, y = 0;
    int intentos = 0;
    
    while (!posicionValida && intentos < 100) {
      x = random(220, 880);
      y = random(150, 550);
      posicionValida = !hayColision(x, y, 40);
      intentos++;
    }
    
    if (posicionValida) {
      addNode(new Node(nextNodeId(), x, y, "transicion"));
    } else {
      mostrarMensaje("⚠️ No hay espacio disponible para crear más estados", color(255, 100, 0));
    }
  }

  void addNode(Node n) {
    if (nodes.size() >= MAX_NODOS) {
      mostrarMensaje("⚠️ Límite máximo alcanzado: " + MAX_NODOS + " estados", color(255, 100, 0));
      return;
    }
    
    if (n.pos.x < 100 || n.pos.x > width - 100 || n.pos.y < 100 || n.pos.y > height - 100) {
      mostrarMensaje("⚠️ No se puede crear estado fuera del área visible", color(255, 100, 0));
      return;
    }
    
    if (hayColision(n.pos.x, n.pos.y, n.radius)) {
      mostrarMensaje("⚠️ No se puede crear estado: hay otro nodo en esa posición", color(255, 100, 0));
      return;
    }
    
    nodes.add(n);
    cambiosSinGuardar = true;
  }
  
  boolean hayColision(float x, float y, float radio) {
    for (Node n : nodes) {
      float distancia = dist(x, y, n.pos.x, n.pos.y);
      if (distancia < radio + n.radius + 10) {
        return true;
      }
    }
    return false;
  }
  
  boolean hayColisionConOtros(Node nodoActual, float x, float y, float radio) {
    for (Node n : nodes) {
      if (n == nodoActual) continue;
      float distancia = dist(x, y, n.pos.x, n.pos.y);
      if (distancia < radio + n.radius + 10) {
        return true;
      }
    }
    return false;
  }

  void display() {
    for (Edge e : edges) e.display();
    for (Node n : nodes) n.display();
    
    if (mensajeError.length() > 0 && millis() - tiempoMensaje < 3000) {
      fill(255, 230, 200);
      stroke(255, 150, 0);
      strokeWeight(2);
      rect(width/2 - 250, 100, 500, 50, 10);
      fill(0);
      textAlign(CENTER, CENTER);
      textSize(14);
      text(mensajeError, width/2, 125);
      textAlign(LEFT);
      noStroke();
    }
  }

  void handleMousePressed() {
    for (Node n : nodes) {
      if (n.over()) {
        if (mouseButton == RIGHT) {
          if (!n.type.equals("inicio") && !n.type.equals("final")) {
            removeNode(n);
            cambiosSinGuardar = true;
          } else {
            mostrarMensaje("⚠️ No se puede eliminar el nodo " + n.type, color(255, 100, 0));
          }
          return;
        }

        if (connectMode) {
          if (connectStart == null) {
            connectStart = n;
            n.selected = true;
          } else {
            if (connectStart.type.equals("inicio") && n.type.equals("final")) {
              mostrarMensaje("⚠️ No se permite conexión directa entre 'inicio' y 'final'", color(255, 0, 0));
              connectStart.selected = false;
              connectStart = null;
              connectMode = false;
              return;
            }
            
            edges.add(new Edge(connectStart, n));
            connectStart.selected = false;
            connectStart = null;
            connectMode = false;
            cambiosSinGuardar = true;
          }
          return;
        } else {
          if (!n.type.equals("inicio") && !n.type.equals("final")) {
            selectedNode = n;
            n.startDrag();
          }
          return;
        }
      }
    }

    for (int i = edges.size()-1; i >= 0; i--) {
      Edge e = edges.get(i);
      if (mouseButton == RIGHT && e.over()) {
        edges.remove(i);
        cambiosSinGuardar = true;
        return;
      }
    }
  }

  void handleMouseReleased() {
    if (selectedNode != null) {
      selectedNode.stopDrag();
      cambiosSinGuardar = true;
    }
    selectedNode = null;
  }

  void deleteSelected() {
    if (selectedNode != null && !selectedNode.type.equals("inicio") && !selectedNode.type.equals("final")) {
      removeNode(selectedNode);
      selectedNode = null;
    }
  }

  void removeNode(Node n) {
    for (int i = edges.size()-1; i >= 0; i--) {
      Edge e = edges.get(i);
      if (e.from == n || e.to == n) edges.remove(i);
    }
    nodes.remove(n);
  }

  void exportJSON(String filename) {
    if (nodes.size() <= 2 && edges.size() == 0) {
      mostrarMensaje("⚠️ Nada que exportar: el flujo está vacío", color(255, 100, 0));
      return;
    }
    
    if (!validarFlujo()) {
      return;
    }
    
    JSONObject json = new JSONObject();
    JSONArray nodesArray = new JSONArray();
    JSONArray edgesArray = new JSONArray();

    for (Node n : nodes) {
      JSONObject jn = new JSONObject();
      jn.setString("id", n.id);
      jn.setFloat("x", n.pos.x);
      jn.setFloat("y", n.pos.y);
      jn.setString("type", n.type);
      jn.setString("animationData", n.animationData != null ? n.animationData : "");
      nodesArray.append(jn);
    }

    for (Edge e : edges) {
      JSONObject je = new JSONObject();
      je.setString("from", e.from.id);
      je.setString("to", e.to.id);
      edgesArray.append(je);
    }

    json.setJSONArray("nodes", nodesArray);
    json.setJSONArray("edges", edgesArray);

    saveJSONObject(json, filename);
    cambiosSinGuardar = false;
    mostrarMensaje("✅ Flujo guardado correctamente en " + filename, EPM_VERDE_BOSQUE);
  }

  void importJSON(String filename) {
    if (cambiosSinGuardar) {
      println("⚠️ Hay cambios sin guardar. Guardando antes de importar...");
      exportJSON("automata_backup.json");
    }
    
    try {
      JSONObject json = loadJSONObject(filename);
      
      if (json == null) {
        mostrarMensaje("⚠️ Error: archivo no encontrado o inválido", color(255, 0, 0));
        return;
      }
      
      JSONArray nodesArray = json.getJSONArray("nodes");
      if (nodesArray == null || nodesArray.size() == 0) {
        mostrarMensaje("⚠️ Error: archivo vacío o sin datos válidos", color(255, 0, 0));
        return;
      }
      
      nodes.clear();
      edges.clear();
      nodeCounter = 0;

      for (int i = 0; i < nodesArray.size(); i++) {
        JSONObject jn = nodesArray.getJSONObject(i);
        Node newNode = new Node(jn.getString("id"), jn.getFloat("x"), jn.getFloat("y"), jn.getString("type"));
        if (jn.hasKey("animationData")) newNode.animationData = jn.getString("animationData");
        nodes.add(newNode);
        if (jn.getString("id").startsWith("S")) {
          int val = int(jn.getString("id").substring(1));
          if (val > nodeCounter) nodeCounter = val;
        }
      }

      JSONArray edgesArray = json.getJSONArray("edges");
      if (edgesArray != null) {
        for (int i = 0; i < edgesArray.size(); i++) {
          JSONObject je = edgesArray.getJSONObject(i);
          Node from = findNodeById(je.getString("from"));
          Node to = findNodeById(je.getString("to"));
          if (from != null && to != null) edges.add(new Edge(from, to));
        }
      }
      
      cambiosSinGuardar = false;
      mostrarMensaje("✅ Flujo importado correctamente", EPM_VERDE_BOSQUE);
    } catch (Exception e) {
      mostrarMensaje("⚠️ Error al importar: " + e.getMessage(), color(255, 0, 0));
    }
  }

  Node findNodeById(String id) {
    for (Node n : nodes) if (n.id.equals(id)) return n;
    return null;
  }
  
  boolean validarFlujo() {
    Node inicio = null;
    Node finalNode = null;
    
    for (Node n : nodes) {
      if (n.id.equals("inicio")) inicio = n;
      if (n.id.equals("final")) finalNode = n;
    }
    
    if (inicio == null) {
      mostrarMensaje("⚠️ Estado inicial no definido", color(255, 0, 0));
      return false;
    }
    
    if (finalNode == null) {
      mostrarMensaje("⚠️ Estado final no definido", color(255, 0, 0));
      return false;
    }
    
    ArrayList<Node> visitados = new ArrayList<Node>();
    visitarNodos(inicio, visitados);
    
    if (visitados.size() < nodes.size()) {
      mostrarMensaje("⚠️ Flujo incompleto: hay estados no conectados", color(255, 0, 0));
      return false;
    }
    
    return true;
  }
  
  void visitarNodos(Node actual, ArrayList<Node> visitados) {
    if (visitados.contains(actual)) return;
    visitados.add(actual);
    
    for (Edge e : edges) {
      if (e.from == actual) {
        visitarNodos(e.to, visitados);
      }
    }
  }
  
  void mostrarMensaje(String msg, color col) {
    mensajeError = msg;
    tiempoMensaje = millis();
    println(msg);
  }
}

// --------------------------------------------------------------
// CLASE NODE
// --------------------------------------------------------------
class Node {
  String id;
  PVector pos;
  String type;
  boolean selected = false;
  boolean dragging = false;
  PVector offset;
  String animationData = "";
  float radius = 40;
  boolean editandoNombre = false;
  String nombreTemporal = "";
  PVector posicionAnterior;

  Node(String id, float x, float y, String type) {
    this.id = id;
    this.pos = new PVector(x, y);
    this.type = type;
  }

  void display() {
    if (dragging) fill(EPM_VERDE_CLARO);
    else if (type.equals("inicio")) fill(EPM_VERDE_BOSQUE);
    else if (type.equals("final")) fill(200, 70, 70);
    else fill(EPM_VERDE_CITRICO);

    stroke(selected ? EPM_VERDE_BOSQUE : (editandoNombre ? color(255, 150, 0) : EPM_GRIS));
    strokeWeight(selected || editandoNombre ? 4 : 2);
    ellipse(pos.x, pos.y, radius*2, radius*2);
    
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(14);
    
    if (editandoNombre) {
      text(nombreTemporal + "_", pos.x, pos.y);
    } else {
      text(id, pos.x, pos.y);
    }
  }

  boolean over() {
    return dist(mouseX, mouseY, pos.x, pos.y) < radius;
  }

  void startDrag() {
    dragging = true;
    offset = new PVector(mouseX - pos.x, mouseY - pos.y);
    posicionAnterior = pos.copy();
  }

  void stopDrag() {
    dragging = false;
    if (diagram.hayColisionConOtros(this, pos.x, pos.y, radius)) {
      pos = posicionAnterior.copy();
      diagram.mostrarMensaje("⚠️ No se puede colocar: hay otro nodo en esa posición", color(255, 100, 0));
    }
  }

  void update() {
    if (dragging) {
      float newX = mouseX - offset.x;
      float newY = mouseY - offset.y;
      
      pos.x = constrain(newX, radius + 10, width - radius - 10);
      pos.y = constrain(newY, radius + 80, height - radius - 10);
    }
  }
  
  void iniciarEdicionNombre() {
    if (type.equals("inicio") || type.equals("final")) {
      diagram.mostrarMensaje("⚠️ No se puede editar el nombre de " + type, color(255, 100, 0));
      return;
    }
    editandoNombre = true;
    nombreTemporal = id;
  }

  void finalizarEdicionNombre() {
    if (nombreTemporal.length() > 0) {
      id = nombreTemporal;
    }
    editandoNombre = false;
    nombreTemporal = "";
  }

  void cancelarEdicionNombre() {
    editandoNombre = false;
    nombreTemporal = "";
  }
}

// --------------------------------------------------------------
// CLASE EDGE
// --------------------------------------------------------------
class Edge {
  Node from, to;
  Edge(Node from, Node to) {
    this.from = from;
    this.to = to;
  }

  void display() {
    stroke(EPM_GRIS);
    strokeWeight(2);
    
    if (from == to) {
      float cx = from.pos.x;
      float cy = from.pos.y - from.radius - 28;
      float r = 30;
      noFill();
      stroke(EPM_GRIS);
      strokeWeight(2.2);
      ellipse(cx, cy, r*2, r*2);

      float angle = -PI/3;
      float tipX = cx + r * cos(angle);
      float tipY = cy + r * sin(angle);
      pushMatrix();
      translate(tipX, tipY);
      rotate(angle + PI/2);
      fill(EPM_GRIS);
      noStroke();
      triangle(0,0,-8,-5,-8,5);
      popMatrix();
    } else {
      float dx = to.pos.x - from.pos.x;
      float dy = to.pos.y - from.pos.y;
      float ang = atan2(dy, dx);
      float startX = from.pos.x + cos(ang) * from.radius;
      float startY = from.pos.y + sin(ang) * from.radius;
      float endX = to.pos.x - cos(ang) * to.radius;
      float endY = to.pos.y - sin(ang) * to.radius;
      line(startX, startY, endX, endY);

      pushMatrix();
      translate(endX, endY);
      rotate(ang);
      fill(EPM_GRIS);
      noStroke();
      triangle(0,0,-10,-6,-10,6);
      popMatrix();
    }
  }

  boolean over() {
    if (from == to) {
      float cx = from.pos.x;
      float cy = from.pos.y - from.radius - 28;
      float r = 30;
      float d = dist(mouseX, mouseY, cx, cy);
      return abs(d - r) < 12;
    } else {
      return distPointLine(mouseX, mouseY, from.pos, to.pos) < 8;
    }
  }

  float distPointLine(float x, float y, PVector a, PVector b) {
    float A = x - a.x;
    float B = y - a.y;
    float C = b.x - a.x;
    float D = b.y - a.y;
    float dot = A * C + B * D;
    float len_sq = C * C + D * D;
    float param = (len_sq != 0) ? dot / len_sq : -1;
    float xx, yy;
    if (param < 0) {
      xx = a.x;
      yy = a.y;
    } else if (param > 1) {
      xx = b.x;
      yy = b.y;
    } else {
      xx = a.x + param * C;
      yy = a.y + param * D;
    }
    return dist(x, y, xx, yy);
  }
}

// --------------------------------------------------------------
// CLASE BUTTON
// --------------------------------------------------------------
class Button {
  float x, y, w, h;
  String label;
  Button(float x, float y, float w, float h, String label) {
    this.x = x; this.y = y; this.w = w; this.h = h; this.label = label;
  }

  void display() {
    display(false);
  }

  void display(boolean active) {
    stroke(EPM_GRIS);
    strokeWeight(2);
    if (active) {
      fill(EPM_VERDE_BOSQUE);
    } else if (over()) {
      fill(EPM_VERDE_CLARO);
    } else {
      fill(EPM_VERDE_CITRICO);
    }
    rect(x, y, w, h, 10);
    
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(14);
    text(label, x + w/2, y + h/2);
    textAlign(LEFT);
  }

  boolean over() {
    return mouseX > x && mouseX < x + w && mouseY > y && mouseY < y + h;
  }
}
