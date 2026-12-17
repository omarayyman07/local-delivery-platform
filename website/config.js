// Settings for the website. Every value can be changed with an environment variable,
// so the same code runs on any machine without editing it.
module.exports = {
  port: Number(process.env.PORT) || 3000,

  sessionSecret: process.env.SESSION_SECRET || 'team59-local-delivery-milestone3',

  db: {
    // SQL Server instance. Examples: (localdb)\MSSQLLocalDB   localhost   localhost\SQLEXPRESS
    server: process.env.DB_SERVER || '(localdb)\\MSSQLLocalDB',
    // The database created by the given Milestone 2 script (MS3_Database_Solution.sql)
    database: process.env.DB_NAME || 'LocalDeliveryMarketplace_Team_00',
    // Leave DB_USER empty to sign in with Windows authentication.
    user: process.env.DB_USER || '',
    password: process.env.DB_PASSWORD || '',
    // ODBC drivers tried in this order until one connects.
    drivers: (process.env.DB_DRIVER ? [process.env.DB_DRIVER] : [])
      .concat(['ODBC Driver 18 for SQL Server', 'ODBC Driver 17 for SQL Server', 'SQL Server Native Client 11.0', 'SQL Server'])
  }
};
