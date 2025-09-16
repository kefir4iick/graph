import Foundation

protocol GraphProtocol {
    var numVertices: Int { get }
    var adjList: [[(vertex: Int, weight: Int)]] { get set }
    
    mutating func addVertex()
    mutating func addEdge(_ u: Int, _ v: Int, _ w: Int)
    mutating func removeEdge(_ u: Int, _ v: Int)
    mutating func removeVertex(_ v: Int)
    
    func toAdjMatrix() -> [[Int]]
    mutating func fromAdjMatrix(_ matrix: [[Int]])
    func printGraph()
}

extension GraphProtocol {
    mutating func addVertex() {
        adjList.append([])
    }
    
    func toAdjMatrix() -> [[Int]] {
        var matrix = Array(repeating: Array(repeating: 0, count: numVertices + 1),
                           count: numVertices + 1)
        
        for u in 1...numVertices {
            for edge in adjList[u] {
                matrix[u][edge.vertex] = edge.weight
            }
        }
        return matrix
    }
    
    mutating func fromAdjMatrix(_ matrix: [[Int]]) {
        let n = matrix.count - 1
        adjList = Array(repeating: [], count: n + 1)
        for u in 1...n {
            for v in 1...n {
                if matrix[u][v] != 0 {
                    adjList[u].append((v, matrix[u][v]))
                }
            }
        }
    }
    
    func printGraph() {
        for u in 1...numVertices {
            var line = "\(u): "
            for edge in adjList[u] {
                line += "(\(edge.vertex), w=\(edge.weight)) "
            }
            print(line)
        }
    }
}

struct Graph: GraphProtocol {
    private(set) var numVertices: Int
    var adjList: [[(vertex: Int, weight: Int)]]
    let isDirected: Bool
    let isWeighted: Bool
    
    init(_ n: Int, directed: Bool = false, weighted: Bool = false) {
        self.numVertices = n
        self.adjList = Array(repeating: [], count: n + 1)
        self.isDirected = directed
        self.isWeighted = weighted
    }
    
    init(erdosRenyi n: Int, p: Double, directed: Bool = false, weighted: Bool = false,
         minWeight: Int = 1, maxWeight: Int = 10) {
        
        self.numVertices = n
        self.adjList = Array(repeating: [], count: n + 1)
        self.isDirected = directed
        self.isWeighted = weighted
        
        for u in 1...n {
            if directed {
                for v in 1...n where u != v {
                    if Double.random(in: 0...1) <= p {
                        let weight = weighted ? Int.random(in: minWeight...maxWeight) : 1
                        adjList[u].append((v, weight))
                    }
                }
            } else {
                if u < n {
                    for v in (u+1)...n {
                        if Double.random(in: 0...1) <= p {
                            let weight = weighted ? Int.random(in: minWeight...maxWeight) : 1
                            adjList[u].append((v, weight))
                            adjList[v].append((u, weight))
                        }
                    }
                }
            }
        }
    }
    
    mutating func addEdge(_ u: Int, _ v: Int, _ w: Int = 1) {
        guard isValidVertex(u) && isValidVertex(v) else {
            print("invalid vertex (vertices must be between 1 and \(numVertices))")
            return
        }
        
        let weight = isWeighted ? w : 1
        adjList[u].append((v, weight))
        
        if !isDirected && u != v {
            adjList[v].append((u, weight))
        }
    }
    
    mutating func removeEdge(_ u: Int, _ v: Int) {
        guard isValidVertex(u) && isValidVertex(v) else {
            print("invalid vertex")
            return
        }
        
        adjList[u].removeAll { $0.vertex == v }
        
        if !isDirected {
            adjList[v].removeAll { $0.vertex == u }
        }
    }
    
    mutating func removeVertex(_ v: Int) {
        guard isValidVertex(v) else {
            print("invalid vertex")
            return
        }
        
        for u in 1...numVertices {
            adjList[u].removeAll { $0.vertex == v }
            for i in 0..<adjList[u].count {
                if adjList[u][i].vertex > v {
                    adjList[u][i].vertex -= 1
                }
            }
        }
        
        adjList.remove(at: v)
        numVertices -= 1
    }
    
    private func isValidVertex(_ v: Int) -> Bool {
        return v >= 1 && v <= numVertices
    }
    
    mutating func addEdges(_ edges: [(Int, Int, Int)]) {
        for edge in edges {
            addEdge(edge.0, edge.1, edge.2)
        }
    }
    
    mutating func addEdges(_ edges: [(Int, Int)]) {
        for edge in edges {
            addEdge(edge.0, edge.1)
        }
    }
    
    func getNeighbors(_ v: Int) -> [Int] {
        guard isValidVertex(v) else { return [] }
        return adjList[v].map { $0.vertex }
    }
    
    func hasEdge(_ u: Int, _ v: Int) -> Bool {
        guard isValidVertex(u) && isValidVertex(v) else { return false }
        return adjList[u].contains { $0.vertex == v }
    }
    
    func getDegree(_ v: Int) -> Int {
        guard isValidVertex(v) else { return 0 }
        return adjList[v].count
    }
    
    func exportDotAndRender() {
        let desktop = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")
        let dotPath = desktop.appendingPathComponent("graph.dot").path
        let imagePath = desktop.appendingPathComponent("graph.png").path
        
        var dot = isDirected ? "digraph G {\n" : "graph G {\n"
        dot += "  node [shape=circle];\n"
        
        for u in 1...numVertices {
            for edge in adjList[u] {
                if isDirected {
                    dot += "  \(u) -> \(edge.vertex)"
                } else {
                    if u < edge.vertex {
                        dot += "  \(u) -- \(edge.vertex)"
                    } else {
                        continue
                    }
                }
                
                if isWeighted {
                    dot += " [label=\"\(edge.weight)\"]"
                }
                dot += ";\n"
            }
        }
        dot += "}\n"
        
        do {
            try dot.write(toFile: dotPath, atomically: true, encoding: .utf8)
            print("dot file saved in \(dotPath)")
            
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/dot")  // can be another path (this path is valid only if it was installed with homebrew, but i'm not sure)
            process.arguments = ["-Tpng", dotPath, "-o", imagePath]
            
            try process.run()
            process.waitUntilExit()
            
            if process.terminationStatus == 0 {
                print("png saved in \(imagePath)")
            } else {
                print("graphviz can't create png")
            }
        } catch {
            print("error: \(error)")
        }
    }
}

var randomGraph = Graph(erdosRenyi: 8, p: 0.4, directed: false, weighted: true, minWeight: 1, maxWeight: 20)

print("random graph (erdosRenyi):")
randomGraph.printGraph()

print("\nadj matrix:")
let matrix = randomGraph.toAdjMatrix()
for i in 1...randomGraph.numVertices {
    let row = (1...randomGraph.numVertices).map { matrix[i][$0] }
    print("\(i): \(row)")
}

randomGraph.exportDotAndRender()
