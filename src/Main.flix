import java.sql.{DriverManager, Statement => JStatement, SQLException}
import java.lang.Class
import java.lang.Exception

pub enum JDBCError {
    case Error(SQLException)
}

eff Statement {
    def execute(sql: String): Result[JDBCError, Unit]
}

eff Connection {
    def createStatement(): JStatement
}

pub enum ConnectionParameters {
    case Parameters({ url = String, class = String })
}

def withStatementScope(f: Unit -> a \ ef): a \ { ef - Statement + Connection } =
    let statement = Connection.createStatement();
    run {
        let res = f();
        unsafe IO { statement.close() };
        res
    } with handler Statement {
        def execute(sql, r) = 
            let _ = unsafe IO { statement.execute(sql) };
            r(Ok())
    }

def withConnectionScope(parameters: ConnectionParameters, f: Unit -> a \ ef): a \ { ef - Connection } = 
    let params = match parameters {
        case ConnectionParameters.Parameters(params) => params
    };
    Debug.dprintln("Hey?");
    try {
        discard unsafe IO { Class.forName(params#class) }
    } catch {
         case _: Exception => Debug.dprintln("!!")
    };
    Debug.dprintln("Ready");
    let connection = unsafe IO { DriverManager.getConnection(params#url) };
    run {
        let result = f();
        unsafe IO { connection.close() };
        result
    } with handler Connection {
        def createStatement(resume) = {
            resume(unsafe IO { connection.createStatement() })
        }
    } 

def main(): Unit \ { IO } = 
    println("Hello, World!");

    run {
        match Statement.execute("") {
            case Ok(_) => println("Executed successfully")
            case Err(_) => println("faild with error")
        }
    } with withStatementScope
      with withConnectionScope(ConnectionParameters.Parameters({ url = "jdbc:sqlite:sample.db", class = "org.sqlite.JDBC" }))


