import React, { useState, useEffect, createContext, useContext } from 'react';
import { initializeApp } from 'firebase/app';
import { getAuth, signInAnonymously, signInWithCustomToken, onAuthStateChanged, createUserWithEmailAndPassword, signInWithEmailAndPassword, signOut } from 'firebase/auth';
import { getFirestore, collection, query, onSnapshot, doc, setDoc, addDoc, updateDoc, deleteDoc, serverTimestamp, where, getDocs, orderBy } from 'firebase/firestore';
import { PieChart, Pie, BarChart, Bar, LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts';
import { Cell } from 'recharts'; // Import Cell for PieChart colors


// Auth Context for managing user authentication state
const AuthContext = createContext(null);

// Simple Message Box Component
const MessageBox = ({ message, onClose }) => (
  <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
    <div className="bg-white rounded-lg shadow-xl w-full max-w-sm p-6 text-center">
      <p className="text-lg font-semibold text-gray-800 mb-4">{message}</p>
      <button
        onClick={onClose}
        className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
      >
        OK
      </button>
    </div>
  </div>
);

// Simple Confirmation Modal Component
const ConfirmationModal = ({ message, onConfirm, onCancel }) => (
  <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
    <div className="bg-white rounded-lg shadow-xl w-full max-w-sm p-6 text-center">
      <p className="text-lg font-semibold text-gray-800 mb-6">{message}</p>
      <div className="flex justify-center space-x-4">
        <button
          onClick={onCancel}
          className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
        >
          Cancel
        </button>
        <button
          onClick={onConfirm}
          className="bg-red-600 hover:bg-red-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
        >
          Confirm
        </button>
      </div>
    </div>
  </div>
);


// Main App component
function App() {
  const [db, setDb] = useState(null);
  const [auth, setAuth] = useState(null);
  const [userId, setUserId] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [selectedPage, setSelectedPage] = useState('dashboard'); // State for selected page
  const [isAuthenticated, setIsAuthenticated] = useState(false); // New state for authentication status

  // Firebase initialization and authentication
  useEffect(() => {
    try {
      const firebaseConfig = typeof __firebase_config !== 'undefined' ? JSON.parse(__firebase_config) : {};
      const app = initializeApp(firebaseConfig);
      const firestoreDb = getFirestore(app);
      const firebaseAuth = getAuth(app);

      setDb(firestoreDb);
      setAuth(firebaseAuth);

      const initialAuthToken = typeof __initial_auth_token !== 'undefined' ? __initial_auth_token : null;

      const signIn = async () => {
        try {
          if (initialAuthToken) {
            await signInWithCustomToken(firebaseAuth, initialAuthToken);
          } else {
            // For a login page, we don't automatically sign in anonymously
            // We wait for the user to explicitly log in
          }
        } catch (e) {
          console.error("Firebase authentication error during initial sign-in:", e);
          setError("Failed to authenticate with Firebase initially.");
        } finally {
          setLoading(false);
        }
      };

      const unsubscribe = onAuthStateChanged(firebaseAuth, (user) => {
        if (user) {
          setUserId(user.uid);
          setIsAuthenticated(true);
          console.log("User authenticated:", user.uid);
        } else {
          setUserId(null);
          setIsAuthenticated(false);
        }
        setLoading(false);
      });

      if (initialAuthToken) {
        signIn();
      } else {
        setLoading(false);
      }

      return () => unsubscribe();
    } catch (e) {
      console.error("Firebase initialization error:", e);
      setError("Failed to initialize Firebase.");
      setLoading(false);
    }
  }, []);


  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-screen bg-gray-100">
        <div className="text-xl font-semibold text-gray-700">Loading CRM...</div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="flex items-center justify-center min-h-screen bg-red-100 text-red-700">
        <div className="text-xl font-semibold">{error} Please try again later.</div>
      </div>
    );
  }

  // Determine the app ID for Firestore collection paths
  const appId = typeof __app_id !== 'undefined' ? __app_id : 'default-app-id';

  // Function to render the selected page component
  const renderPage = () => {
    switch (selectedPage) {
      case 'dashboard':
        return <Dashboard />;
      case 'sales-progress-south-africa':
        return <SalesProgressPage countryFilter="South Africa" title="Sales Progress - South Africa Projects" />;
      case 'sales-progress-zambia':
        return <SalesProgressPage countryFilter="Zambia" title="Sales Progress - Zambia Projects" />;
      case 'sales-progress-botswana':
        return <SalesProgressPage countryFilter="Botswana" title="Sales Progress - Botswana Projects" />;
      case 'sales-progress-namibia':
        return <SalesProgressPage countryFilter="Namibia" title="Sales Progress - Namibia Projects" />;
      case 'sales-progress-zanzibar':
        return <SalesProgressPage countryFilter="Zanzibar" title="Sales Progress - Zanzibar Projects" />;
      case 'sales-progress-deferred': // New deferred page
        return <SalesProgressPage statusFilter="Deferred" title="Sales Progress - Deferred Projects" />;
      case 'leads':
        return <LeadsPage />;
      case 'contacts':
        return <ContactsPage />;
      case 'companies':
        return <CompaniesPage />;
      case 'activities':
        return <ActivitiesPage />;
      case 'reports':
        return <ReportsPage />;
      case 'gemini-ai':
        return <AIAgentPage />;
      default:
        return <Dashboard />;
    }
  };

  // Provide auth and db instances via context
  return (
    <AuthContext.Provider value={{ db, auth, userId, appId }}>
      {!isAuthenticated ? (
        <LoginPage />
      ) : (
        <div className="min-h-screen bg-gray-100 font-sans antialiased text-gray-800 flex">
          <SideMenu selectedPage={selectedPage} setSelectedPage={setSelectedPage} />
          <div className="flex-1 flex flex-col">
            <Header userId={userId} />
            <main className="container mx-auto p-4 md:p-8 flex-1">
              {renderPage()}
            </main>
          </div>
        </div>
      )}
    </AuthContext.Provider>
  );
}

// Login Page Component
const LoginPage = () => {
  const { auth } = useContext(AuthContext);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isRegistering, setIsRegistering] = useState(false);
  const [loginError, setLoginError] = useState('');
  const [showMessage, setShowMessage] = useState(false);
  const [messageContent, setMessageContent] = useState('');

  const handleAuth = async (e) => {
    e.preventDefault();
    setLoginError(''); // Clear previous errors

    if (!auth) {
      setLoginError("Firebase Auth not initialized.");
      return;
    }

    try {
      if (isRegistering) {
        await createUserWithEmailAndPassword(auth, email, password);
        setMessageContent("Registration successful! You are now logged in.");
        setShowMessage(true);
      } else {
        await signInWithEmailAndPassword(auth, email, password);
      }
    } catch (error) {
      console.error("Authentication error:", error);
      // More user-friendly error messages
      if (error.code === 'auth/invalid-email') {
        setLoginError('Invalid email address format.');
      } else if (error.code === 'auth/user-disabled') {
        setLoginError('This user account has been disabled.');
      } else if (error.code === 'auth/user-not-found' || error.code === 'auth/wrong-password' || error.code === 'auth/invalid-credential') {
        setLoginError('Invalid email or password.');
      } else {
        setLoginError('Authentication failed. Please try again.');
      }
    }
  };

  return (
    <div className="flex items-center justify-center min-h-screen bg-gradient-to-br from-blue-500 to-indigo-700">
      <div className="bg-white p-8 rounded-lg shadow-2xl w-full max-w-md transform transition-all duration-300 hover:scale-105">
        <h2 className="text-3xl font-bold text-gray-800 mb-6 text-center">
          {isRegistering ? 'Register' : 'Login'} to CRM
        </h2>
        <form onSubmit={handleAuth} className="space-y-5">
          <div>
            <label htmlFor="email" className="block text-sm font-medium text-gray-700 mb-1">Email</label>
            <input
              type="email"
              id="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full p-3 border border-gray-300 rounded-md focus:ring-blue-500 focus:border-blue-500 transition duration-150 ease-in-out"
              placeholder="your.email@example.com"
              required
            />
          </div>
          <div>
            <label htmlFor="password" className="block text-sm font-medium text-gray-700 mb-1">Password</label>
            <input
              type="password"
              id="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full p-3 border border-gray-300 rounded-md focus:ring-blue-500 focus:border-blue-500 transition duration-150 ease-in-out"
              placeholder="********"
              required
            />
          </div>
          {loginError && (
            <p className="text-red-600 text-sm text-center">{loginError}</p>
          )}
          <button
            type="submit"
            className="w-full bg-blue-600 hover:bg-blue-700 text-white font-bold py-3 px-4 rounded-md shadow-lg transition duration-300 ease-in-out transform hover:scale-100"
          >
            {isRegistering ? 'Register' : 'Login'}
          </button>
        </form>
        <div className="mt-6  text-center">
          <button
            onClick={() => setIsRegistering(!isRegistering)}
            className="text-blue-600 hover:text-blue-800 text-sm font-semibold transition duration-150 ease-in-out"
          >
            {isRegistering ? 'Already have an account? Login' : 'Need an account? Register'}
          </button>
        </div>
      </div>
      {showMessage && <MessageBox message={messageContent} onClose={() => setShowMessage(false)} />}
    </div>
  );
};

// Side Menu Component
const SideMenu = ({ selectedPage, setSelectedPage }) => {
  const { auth } = useContext(AuthContext);
  const [showLogoutConfirm, setShowLogoutConfirm] = useState(false);
  const [showSalesSubMenu, setShowSalesSubMenu] = useState(false); // State for toggling sales sub-menu

  const handleLogout = async () => {
    setShowLogoutConfirm(true);
  };

  const confirmLogout = async () => {
    try {
      await signOut(auth);
    } catch (error) {
      console.error("Error logging out:", error);
    } finally {
      setShowLogoutConfirm(false);
    }
  };

  const cancelLogout = () => {
    setShowLogoutConfirm(false);
  };

  const menuItems = [
    { id: 'dashboard', name: 'Dashboard', icon: '🏠' },
    {
      id: 'sales-progress',
      name: 'Sales Progress',
      icon: '📈',
      isParent: true,
      children: [
        { id: 'sales-progress-south-africa', name: 'South Africa', icon: '🇿🇦' },
        { id: 'sales-progress-zambia', name: 'Zambia', icon: '🇿🇲' },
        { id: 'sales-progress-botswana', name: 'Botswana', icon: '🇧🇼' },
        { id: 'sales-progress-namibia', name: 'Namibia', icon: '🇳🇦' },
        { id: 'sales-progress-zanzibar', name: 'Zanzibar', icon: '🇹🇿' },
        { id: 'sales-progress-deferred', name: 'Deferred', icon: '⏳' }, // New deferred page item
      ]
    },
    { id: 'leads', name: 'Leads', icon: '👤' },
    { id: 'contacts', name: 'Contacts', icon: '👥' },
    { id: 'companies', name: 'Companies', icon: '🏢' },
    { id: 'activities', name: 'Activities', icon: '📝' },
    { id: 'reports', name: 'Reports', icon: '📊' },
    { id: 'gemini-ai', name: 'Gemini AI', icon: '🤖' }, // Updated name and ID
  ];

  return (
    <aside className="w-64 bg-gray-800 text-white min-h-screen p-4 shadow-xl hidden md:flex flex-col">
      <div className="text-2xl font-bold text-center mb-8 text-blue-300">CRM Nav</div>
      <nav className="flex-1">
        <ul>
          {menuItems.map(item => (
            <li key={item.id} className="mb-2">
              {item.isParent ? (
                <>
                  <button
                    onClick={() => setShowSalesSubMenu(!showSalesSubMenu)}
                    className={`flex items-center justify-between w-full text-left py-2 px-4 rounded-lg transition duration-200 ease-in-out
                      ${selectedPage.startsWith('sales-progress') ? 'bg-blue-600 text-white shadow-md' : 'hover:bg-gray-700 text-gray-300'}`}
                  >
                    <div className="flex items-center">
                      <span className="mr-3 text-xl">{item.icon}</span>
                      <span className="font-semibold">{item.name}</span>
                    </div>
                    <span>{showSalesSubMenu ? '🔽' : '▶️'}</span>
                  </button>
                  {showSalesSubMenu && (
                    <ul className="ml-4 mt-2 border-l border-gray-700">
                      {item.children.map(child => (
                        <li key={child.id} className="mb-1">
                          <button
                            onClick={() => setSelectedPage(child.id)}
                            className={`flex items-center w-full text-left py-2 px-4 rounded-lg transition duration-200 ease-in-out
                              ${selectedPage === child.id ? 'bg-blue-700 text-white shadow-md' : 'hover:bg-gray-600 text-gray-400'}`}
                          >
                            <span className="mr-3 text-xl">{child.icon}</span>
                            <span>{child.name}</span>
                          </button>
                        </li>
                      ))}
                    </ul>
                  )}
                </>
              ) : (
                <button
                  onClick={() => setSelectedPage(item.id)}
                  className={`flex items-center w-full text-left py-2 px-4 rounded-lg transition duration-200 ease-in-out
                    ${selectedPage === item.id ? 'bg-blue-600 text-white shadow-md' : 'hover:bg-gray-700 text-gray-300'}`}
                >
                  <span className="mr-3 text-xl">{item.icon}</span>
                  <span className="font-semibold">{item.name}</span>
                </button>
              )}
            </li>
          ))}
        </ul>
      </nav>
      <div className="mt-auto pt-4 border-t border-gray-700">
        <button
          onClick={handleLogout}
          className="flex items-center w-full text-left py-2 px-4 rounded-lg bg-red-600 hover:bg-red-700 text-white font-bold shadow-md transition duration-300 ease-in-out transform hover:scale-105"
        >
          <span className="mr-3 text-xl">🚪</span>
          <span>Logout</span>
        </button>
      </div>
      {showLogoutConfirm && (
        <ConfirmationModal
          message="Are you sure you want to log out?"
          onConfirm={confirmLogout}
          onCancel={cancelLogout}
        />
      )}
    </aside>
  );
};

// Header component
const Header = ({ userId }) => {
  return (
    <header className="bg-gradient-to-r from-blue-600 to-indigo-700 text-white shadow-lg p-4 md:p-6 rounded-b-lg">
      <div className="container mx-auto flex flex-col md:flex-row justify-between items-center">
        <h1 className="text-3xl md:text-4xl font-bold tracking-tight mb-2 md:mb-0">Internal CRM</h1>
        {userId && (
          <div className="text-sm md:text-base bg-blue-700 bg-opacity-70 px-4 py-2 rounded-full shadow-inner">
            Logged in as: <span className="font-mono text-blue-200">{userId}</span>
          </div>
        )}
      </div>
    </header>
  );
};

// Dashboard Component
const Dashboard = () => {
  const { db, appId, userId } = useContext(AuthContext);
  const [leads, setLeads] = useState([]);
  const [projects, setProjects] = useState([]); // Renamed from opportunities

  useEffect(() => {
    if (!db || !userId) return;

    // Listen for real-time updates on leads
    const leadsCollectionRef = collection(db, `artifacts/${appId}/public/data/leads`);
    const unsubscribeLeads = onSnapshot(leadsCollectionRef, (snapshot) => {
      const leadsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setLeads(leadsData);
    }, (error) => console.error("Error fetching leads:", error));

    // Listen for real-time updates on projects (formerly opportunities)
    const projectsCollectionRef = collection(db, `artifacts/${appId}/public/data/projects`); // Collection name changed to 'projects'
    const unsubscribeProjects = onSnapshot(projectsCollectionRef, (snapshot) => {
      const projectsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setProjects(projectsData);
    }, (error) => console.error("Error fetching projects:", error));

    return () => {
      unsubscribeLeads();
      unsubscribeProjects();
    };
  }, [db, appId, userId]);

  // Calculate dashboard metrics
  const totalLeads = leads.length;
  const newLeads = leads.filter(lead => lead.status === 'New').length;
  const qualifiedLeads = leads.filter(lead => lead.status === 'Qualified').length;
  const convertedLeads = leads.filter(lead => lead.status === 'Converted').length;

  // New metrics based on projects
  const totalProjects = projects.length;
  const projectsWithPPA = projects.filter(project => project.commercialAgreementPPA).length; // Now a boolean
  const projectsWithFunding = projects.filter(project => project.fundingSecured).length; // Now a boolean
  const totalSolarKWp = projects.reduce((sum, p) => sum + (parseFloat(p.solarKWp) || 0), 0);
  const totalBESSKWh = projects.reduce((sum, p) => sum + (parseFloat(p.bessKWh) || 0), 0);


  // Data for charts
  const leadsByStatusData = Object.entries(
    leads.reduce((acc, lead) => {
      acc[lead.status] = (acc[lead.status] || 0) + 1;
      return acc;
    }, {})
  ).map(([name, value]) => ({ name, value }));

  // Example: Projects by Contract Type (if applicable)
  const projectsByContractTypeData = Object.entries(
    projects.reduce((acc, project) => {
      const type = project.contractType || 'N/A';
      acc[type] = (acc[type] || 0) + 1;
      return acc;
    }, {})
  ).map(([name, value]) => ({ name, value }));

  // Example: Project progress over time based on presentation completed
  const projectsByPresentationStatus = projects.filter(project => project.presentationCompleted).length;
  const projectsNotPresented = projects.length - projectsByPresentationStatus;
  const presentationData = [
    { name: 'Presented', value: projectsByPresentationStatus },
    { name: 'Not Presented', value: projectsNotPresented },
  ];

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Dashboard Overview</h2>
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mb-8">
        <DashboardCard title="Total Leads" value={totalLeads} icon="📊" />
        <DashboardCard title="New Leads" value={newLeads} icon="🆕" />
        <DashboardCard title="Qualified Leads" value={qualifiedLeads} icon="✅" />
        <DashboardCard title="Converted Leads" value={convertedLeads} icon="➡️" />
        <DashboardCard title="Total Projects" value={totalProjects} icon="🏗️" />
        <DashboardCard title="Projects with PPA" value={projectsWithPPA} icon="📄" />
        <DashboardCard title="Projects with Funding" value={projectsWithFunding} icon="💸" />
        <DashboardCard title="Total Solar (KWp)" value={`${totalSolarKWp.toLocaleString()} KWp`} icon="☀️" />
        <DashboardCard title="Total BESS (KWh)" value={`${totalBESSKWh.toLocaleString()} KWh`} icon="🔋" />
      </div>

      <h3 className="text-xl font-bold text-gray-700 mb-4 border-b pb-2">Project & Lead Visualizations</h3>
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Leads by Status</h4>
          <ResponsiveContainer width="100%" height={300}>
            <PieChart>
              <Pie
                data={leadsByStatusData}
                dataKey="value"
                nameKey="name"
                cx="50%"
                cy="50%"
                outerRadius={100}
                fill="#8884d8"
                label
              />
              <Tooltip />
              <Legend />
            </PieChart>
          </ResponsiveContainer>
        </div>

        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Projects by Contract Type</h4>
          <ResponsiveContainer width="100%" height={300}>
            <BarChart data={projectsByContractTypeData}>
              <CartesianGrid strokeDasharray="3 3" />
              <XAxis dataKey="name" />
              <YAxis />
              <Tooltip />
              <Legend />
              <Bar dataKey="value" fill="#82ca9d" />
            </BarChart>
          </ResponsiveContainer>
        </div>

        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Project Presentation Status</h4>
          <ResponsiveContainer width="100%" height={300}>
            <PieChart>
              <Pie
                data={presentationData}
                dataKey="value"
                nameKey="name"
                cx="50%"
                cy="50%"
                outerRadius={100}
                fill="#8884d8"
                label
              >
              </Pie>
              <Tooltip />
              <Legend />
            </PieChart>
          </ResponsiveContainer>
        </div>

        {/* Removed line chart as presentationDate is now a boolean, new charts can be added based on other metrics */}
        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Placeholder for Future Chart</h4>
          <div className="h-[250px] flex items-center justify-center text-gray-500">
            More visualizations to be added here.
          </div>
        </div>
      </div>
    </section>
  );
};

// Reusable Dashboard Card component
const DashboardCard = ({ title, value, icon }) => (
  <div className="bg-blue-50 p-5 rounded-lg shadow-sm flex items-center space-x-4">
    <div className="text-4xl">{icon}</div>
    <div>
      <h3 className="text-lg font-semibold text-blue-800">{title}</h3>
      <p className="text-3xl font-bold text-blue-600">{value}</p>
    </div>
  </div>
);

// Leads Page Component (formerly LeadsSection)
const LeadsPage = () => {
  const { db, appId, userId } = useContext(AuthContext);
  const [leads, setLeads] = useState([]);
  const [showAddLeadModal, setShowAddLeadModal] = useState(false);
  const [editingLead, setEditingLead] = useState(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
  const [leadToDelete, setLeadToDelete] = useState(null);
  const [showDetailsModal, setShowDetailsModal] = useState(false);
  const [selectedLeadDetails, setSelectedLeadDetails] = useState(null);
  const [associatedDocuments, setAssociatedDocuments] = useState([]); // State for documents

  useEffect(() => {
    if (!db || !userId) return;

    const leadsCollectionRef = collection(db, `artifacts/${appId}/public/data/leads`);
    const unsubscribeLeads = onSnapshot(leadsCollectionRef, (snapshot) => {
      const leadsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      // Sort leads: upcoming reminders first, then by creation date
      setLeads(leadsData.sort((a, b) => {
        const aReminderDate = a.reminderDate ? new Date(a.reminderDate) : null;
        const bReminderDate = b.reminderDate ? new Date(b.reminderDate) : null;
        const now = new Date();

        // Overdue reminders first
        const aIsOverdue = aReminderDate && aReminderDate < now && !a.reminderCompleted;
        const bIsOverdue = bReminderDate && bReminderDate < now && !b.reminderCompleted;

        if (aIsOverdue && !bIsOverdue) return -1;
        if (!aIsOverdue && bIsOverdue) return 1;

        // Upcoming reminders next (closest first)
        if (aReminderDate && bReminderDate && !a.reminderCompleted && !b.reminderCompleted) {
          return aReminderDate.getTime() - bReminderDate.getTime();
        }
        if (aReminderDate && !a.reminderCompleted) return -1;
        if (bReminderDate && !b.reminderCompleted) return 1;

        // Completed reminders last, or no reminder
        return (b.createdAt?.toDate() || 0) - (a.createdAt?.toDate() || 0);
      }));
    }, (error) => console.error("Error fetching leads:", error));

    return () => unsubscribeLeads();
  }, [db, appId, userId]);

  // Fetch documents associated with a lead
  useEffect(() => {
    if (!db || !selectedLeadDetails?.id) {
      setAssociatedDocuments([]);
      return;
    }

    const documentsCollectionRef = collection(db, `artifacts/${appId}/public/data/documents`);
    const q = query(documentsCollectionRef, where("associatedId", "==", selectedLeadDetails.id), where("associatedCollection", "==", "leads"));

    const unsubscribeDocs = onSnapshot(q, (snapshot) => {
      const docsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setAssociatedDocuments(docsData);
    }, (error) => console.error("Error fetching associated documents:", error));

    return () => unsubscribeDocs();
  }, [db, appId, selectedLeadDetails?.id]); // Re-fetch when selectedLeadDetails changes


  const addLead = async (leadData, documents) => {
    try {
      const docRef = await addDoc(collection(db, `artifacts/${appId}/public/data/leads`), {
        ...leadData,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        createdBy: userId,
        // Initialize reminder fields
        reminderDate: leadData.reminderDate || '',
        reminderNotes: leadData.reminderNotes || '',
        reminderCompleted: leadData.reminderDate ? false : null, // Set to false if a date is provided, null otherwise
      });

      // Add documents
      for (const docItem of documents) {
        if (docItem.name) { // Only checking for name now, as url is not a real URL
          await addDoc(collection(db, `artifacts/${appId}/public/data/documents`), {
            name: docItem.name,
            // url: docItem.url, // No longer storing a usable URL
            associatedId: docRef.id,
            associatedCollection: 'leads',
            uploadedBy: userId,
            createdAt: serverTimestamp(),
          });
        }
      }
      setShowAddLeadModal(false);
    } catch (e) {
      console.error("Error adding lead:", e);
    }
  };

  const updateLead = async (id, updatedFields, documents) => {
    try {
      const leadDocRef = doc(db, `artifacts/${appId}/public/data/leads`, id);

      // Determine reminderCompleted status based on reminderDate
      const currentLead = leads.find(l => l.id === id);
      let newReminderCompleted = currentLead?.reminderCompleted || null;
      if (updatedFields.reminderDate && !currentLead?.reminderDate) {
        // If a reminder is newly added, set completed to false
        newReminderCompleted = false;
      } else if (!updatedFields.reminderDate) {
        // If reminder is removed, set completed to null
        newReminderCompleted = null;
      }

      await updateDoc(leadDocRef, {
        ...updatedFields,
        updatedAt: serverTimestamp(),
        updatedBy: userId,
        reminderCompleted: newReminderCompleted, // Update reminderCompleted status
      });

      // Handle documents: Delete existing and re-add new/updated ones
      const documentsCollectionRef = collection(db, `artifacts/${appId}/public/data/documents`);
      const existingDocsQuery = query(documentsCollectionRef, where("associatedId", "==", id), where("associatedCollection", "==", "leads"));
      const existingDocsSnap = await getDocs(existingDocsQuery);

      // Delete existing documents for this lead
      for (const docSnap of existingDocsSnap.docs) {
          await deleteDoc(doc(db, `artifacts/${appId}/public/data/documents`, docSnap.id));
      }

      // Add new/updated documents (only name is stored)
      for (const docItem of documents) {
          if (docItem.name) { // Only checking for name now
              await addDoc(collection(db, `artifacts/${appId}/public/data/documents`), {
                  name: docItem.name,
                  // url: docItem.url, // No longer storing a usable URL
                  associatedId: id,
                  associatedCollection: 'leads',
                  uploadedBy: userId,
                  createdAt: serverTimestamp(),
              });
          }
      }

      setEditingLead(null);
      setShowAddLeadModal(false);
      setShowDetailsModal(false); // Close details modal after update
    } catch (e) {
      console.error("Error updating lead:", e);
    }
  };

  const handleDeleteClick = (id) => {
    setLeadToDelete(id);
    setShowDeleteConfirm(true);
  };

  const confirmDeleteLead = async () => {
    try {
      const leadDocRef = doc(db, `artifacts/${appId}/public/data/leads`, leadToDelete);
      await deleteDoc(leadDocRef);

      // Also delete associated documents
      const documentsCollectionRef = collection(db, `artifacts/${appId}/public/data/documents`);
      const q = query(documentsCollectionRef, where("associatedId", "==", leadToDelete), where("associatedCollection", "==", "leads"));
      const querySnapshot = await getDocs(q);
      for (const docSnap of querySnapshot.docs) {
        await deleteDoc(doc(db, `artifacts/${appId}/public/data/documents`, docSnap.id));
      }

      console.log("Lead and associated documents successfully deleted!");
    } catch (e) {
      console.error("Error deleting lead:", e);
    } finally {
      setShowDeleteConfirm(false);
      setLeadToDelete(null);
    }
  };

  const cancelDeleteLead = () => {
    setShowDeleteConfirm(false);
    setLeadToDelete(null);
  };

  const handleEditClick = (lead) => {
    setEditingLead(lead);
    setShowAddLeadModal(true);
    setShowDetailsModal(false); // Close details modal before opening edit
  };

  const handleViewDetailsClick = (lead) => {
    setSelectedLeadDetails(lead);
    setShowDetailsModal(true);
  };

  const handleMarkReminderComplete = async (leadId) => {
    try {
      const leadDocRef = doc(db, `artifacts/${appId}/public/data/leads`, leadId);
      await updateDoc(leadDocRef, {
        reminderCompleted: true,
        updatedAt: serverTimestamp(),
        updatedBy: userId,
      });
      console.log(`Reminder for lead ${leadId} marked as complete.`);
    } catch (e) {
      console.error("Error marking reminder complete:", e);
    }
  };

  const handleClearReminder = async (leadId) => {
    try {
      const leadDocRef = doc(db, `artifacts/${appId}/public/data/leads`, leadId);
      await updateDoc(leadDocRef, {
        reminderDate: '',
        reminderNotes: '',
        reminderCompleted: null,
        updatedAt: serverTimestamp(),
        updatedBy: userId,
      });
      console.log(`Reminder for lead ${leadId} cleared.`);
    } catch (e) {
      console.error("Error clearing reminder:", e);
    }
  };

  const filteredLeads = leads.filter(lead =>
    lead.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
    lead.company.toLowerCase().includes(searchTerm.toLowerCase()) ||
    lead.email.toLowerCase().includes(searchTerm.toLowerCase()) ||
    (lead.reminderNotes && lead.reminderNotes.toLowerCase().includes(searchTerm.toLowerCase()))
  );

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Lead Management</h2>
      <div className="flex flex-col md:flex-row justify-between items-center mb-6 space-y-4 md:space-y-0">
        <input
          type="text"
          placeholder="Search leads..."
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/3 focus:ring-blue-500 focus:border-blue-500"
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
        />
        <button
          onClick={() => { setEditingLead(null); setShowAddLeadModal(true); }}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-300 ease-in-out transform hover:scale-105"
        >
          Add New Lead
        </button>
      </div>

      <div className="overflow-x-auto">
        <table className="min-w-full bg-white rounded-lg shadow-sm">
          <thead className="bg-gray-200">
            <tr>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Name</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Company</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Email</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Status</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Reminder</th> {/* New Reminder Column */}
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Actions</th>
            </tr>
          </thead>
          <tbody>
            {filteredLeads.length > 0 ? (
              filteredLeads.map(lead => {
                const reminderDate = lead.reminderDate ? new Date(lead.reminderDate) : null;
                const isOverdue = reminderDate && reminderDate < new Date() && !lead.reminderCompleted;
                const isUpcoming = reminderDate && reminderDate >= new Date() && !lead.reminderCompleted;

                return (
                  <tr
                    key={lead.id}
                    className={`border-b border-gray-200 hover:bg-gray-50 ${isOverdue ? 'bg-red-50' : isUpcoming ? 'bg-yellow-50' : ''}`}
                  >
                    <td className="py-3 px-4">{lead.name}</td>
                    <td className="py-3 px-4">{lead.company}</td>
                    <td className="py-3 px-4">{lead.email}</td>
                    <td className="py-3 px-4">
                      <LeadStatusBadge status={lead.status} />
                    </td>
                    <td className="py-3 px-4 text-sm">
                      {reminderDate ? (
                        <div className="flex flex-col">
                          <span className={`${isOverdue ? 'text-red-600 font-bold' : isUpcoming ? 'text-yellow-600' : 'text-green-600'}`}>
                            {lead.reminderCompleted ? 'Completed: ' : isOverdue ? 'Overdue: ' : 'Due: '}
                            {reminderDate.toLocaleDateString()}
                          </span>
                          {lead.reminderNotes && <span className="text-gray-600 italic text-xs">{lead.reminderNotes}</span>}
                          {!lead.reminderCompleted && (
                            <div className="mt-1 flex space-x-1">
                              <button
                                onClick={() => handleMarkReminderComplete(lead.id)}
                                className="text-green-500 hover:text-green-700 text-xs font-semibold"
                                title="Mark Reminder Complete"
                              >
                                Done
                              </button>
                              <button
                                onClick={() => handleClearReminder(lead.id)}
                                className="text-red-500 hover:text-red-700 text-xs font-semibold"
                                title="Clear Reminder"
                              >
                                Clear
                              </button>
                            </div>
                          )}
                        </div>
                      ) : (
                        <span className="text-gray-400">No Reminder Set</span>
                      )}
                    </td>
                    <td className="py-3 px-4 flex space-x-2">
                      <button
                        onClick={() => handleViewDetailsClick(lead)}
                        className="text-gray-600 hover:text-gray-800 transition duration-150 ease-in-out"
                        title="View Details"
                      >
                        <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                          <path d="M10 12a2 2 0 100-4 2 2 0 000 4z" />
                          <path fillRule="evenodd" d="M.458 10C1.732 5.943 5.522 3 10 3s8.268 2.943 9.542 7c-1.274 4.057-5.064 7-9.542 7S1.732 14.057.458 10zM14 10a4 4 0 11-8 0 4 4 0 018 0z" clipRule="evenodd" />
                        </svg>
                      </button>
                      <button
                        onClick={() => handleEditClick(lead)}
                        className="text-blue-600 hover:text-blue-800 transition duration-150 ease-in-out"
                        title="Edit Lead"
                      >
                        <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                          <path d="M13.586 3.586a2 2 0 112.828 2.828l-.793.793-2.828-2.828.793-.793zm-3.646 3.646l-6 6V17h5l6-6-2.828-2.828z" />
                        </svg>
                      </button>
                      <button
                        onClick={() => handleDeleteClick(lead.id)}
                        className="text-red-600 hover:text-red-800 transition duration-150 ease-in-out"
                        title="Delete Lead"
                      >
                        <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                          <path fillRule="evenodd" d="M9 2a1 1 0 00-.894.553L7.382 4H4a1 1 0 000 2v10a2 2 0 002 2h8a2 2 0 002-2V6a1 1 0 100-2h-3.382l-.724-1.447A1 1 0 0011 2H9zM7 8a1 1 0 012 0v6a1 1 0 11-2 0V8zm5-1a1 1 0 00-1 1v6a1 1 0 102 0V8a1 1 0 00-1-1z" clipRule="evenodd" />
                        </svg>
                      </button>
                    </td>
                  </tr>
                );
              })
            ) : (
              <tr>
                <td colSpan="6" className="py-4 px-4 text-center text-gray-500">No leads found.</td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {showAddLeadModal && (
        <LeadModal
          onClose={() => setShowAddLeadModal(false)}
          onSubmit={editingLead ? updateLead : addLead}
          initialData={editingLead}
          associatedDocuments={associatedDocuments} // Pass for editing existing lead's documents
        />
      )}
      {showDetailsModal && selectedLeadDetails && (
        <LeadDetailsModal
          lead={selectedLeadDetails}
          onClose={() => setShowDetailsModal(false)}
          onEdit={() => handleEditClick(selectedLeadDetails)}
          onDelete={() => handleDeleteClick(selectedLeadDetails.id)}
          documents={associatedDocuments}
        />
      )}
      {showDeleteConfirm && (
        <ConfirmationModal
          message="Are you sure you want to delete this lead?"
          onConfirm={confirmDeleteLead}
          onCancel={cancelDeleteLead}
        />
      )}
    </section>
  );
};

// Lead Status Badge component
const LeadStatusBadge = ({ status }) => {
  let colorClass = '';
  switch (status) {
    case 'New':
      colorClass = 'bg-blue-100 text-blue-800';
      break;
    case 'Contacted':
      colorClass = 'bg-yellow-100 text-yellow-800';
      break;
    case 'Qualified':
      colorClass = 'bg-green-100 text-green-800';
      break;
    case 'Unqualified':
      colorClass = 'bg-red-100 text-red-800';
      break;
    case 'Converted':
      colorClass = 'bg-purple-100 text-purple-800';
      break;
    case 'Bills Sent':
      colorClass = 'bg-indigo-100 text-indigo-800'; // New color
      break;
    case 'Analysis':
      colorClass = 'bg-teal-100 text-teal-800'; // New color
      break;
    case 'Presentation':
      colorClass = 'bg-pink-100 text-pink-800'; // New color
      break;
    default:
      colorClass = 'bg-gray-100 text-gray-800';
  }
  return (
    <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${colorClass}`}>
      {status}
    </span>
  );
};

// Lead Add/Edit Modal
const LeadModal = ({ onClose, onSubmit, initialData, associatedDocuments = [] }) => {
  const [name, setName] = useState(initialData?.name || '');
  const [company, setCompany] = useState(initialData?.company || '');
  const [email, setEmail] = useState(initialData?.email || '');
  const [phone, setPhone] = useState(initialData?.phone || '');
  const [status, setStatus] = useState(initialData?.status || 'New');
  const [source, setSource] = useState(initialData?.source || '');
  const [notes, setNotes] = useState(initialData?.notes || '');
  const [reminderDate, setReminderDate] = useState(initialData?.reminderDate || ''); // New: Reminder Date
  const [reminderNotes, setReminderNotes] = useState(initialData?.reminderNotes || ''); // New: Reminder Notes
  const [documents, setDocuments] = useState(initialData ? [...associatedDocuments] : []); // Documents for the lead
  const MAX_DOCUMENTS = 10;

  const handleFileChange = (e, index) => {
    const file = e.target.files[0];
    if (file) {
      if (documents.length >= MAX_DOCUMENTS && !initialData) { // Prevent adding more if already at limit and not editing existing
        // Using alert for simplicity, replace with MessageBox if desired
        // alert(`You can upload a maximum of ${MAX_DOCUMENTS} documents.`);
        return;
      }

      const updatedDocuments = [...documents];
      // For existing document slots, update; otherwise, add new
      if (index !== undefined) {
        updatedDocuments[index] = { name: file.name, originalFile: file };
      } else {
        updatedDocuments.push({ name: file.name, originalFile: file });
      }
      setDocuments(updatedDocuments);
      e.target.value = ''; // Clear the input so same file can be selected again
    }
  };

  const handleRemoveDocument = (index) => {
    const updatedDocuments = documents.filter((_, i) => i !== index);
    setDocuments(updatedDocuments);
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    const leadData = { name, company, email, phone, status, source, notes, reminderDate, reminderNotes }; // Include new reminder fields
    // When submitting, we only pass the document names, as files aren't really uploaded here.
    const documentsToSave = documents.map(doc => ({ name: doc.name }));

    if (initialData) {
      onSubmit(initialData.id, leadData, documentsToSave);
    } else {
      onSubmit(leadData, documentsToSave);
    }
  };

  return (
    <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
      <div className="bg-white rounded-lg shadow-xl w-full max-w-md p-6 max-h-[90vh] overflow-y-auto">
        <h3 className="text-xl font-bold text-gray-800 mb-4 border-b pb-2">{initialData ? 'Edit Lead' : 'Add New Lead'}</h3>
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="name" className="block text-sm font-medium text-gray-700">Name</label>
            <input
              type="text"
              id="name"
              value={name}
              onChange={(e) => setName(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            />
          </div>
          <div>
            <label htmlFor="company" className="block text-sm font-medium text-gray-700">Company</label>
            <input
              type="text"
              id="company"
              value={company}
              onChange={(e) => setCompany(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            />
          </div>
          <div>
            <label htmlFor="email" className="block text-sm font-medium text-gray-700">Email</label>
            <input
              type="email"
              id="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="phone" className="block text-sm font-medium text-gray-700">Phone</label>
            <input
              type="tel"
              id="phone"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="status" className="block text-sm font-medium text-gray-700">Status</label>
            <select
              id="status"
              value={status}
              onChange={(e) => setStatus(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            >
              {/* Added new status options */}
              {['New', 'Contacted', 'Bills Sent', 'Analysis', 'Presentation', 'Qualified', 'Unqualified', 'Converted'].map(s => (
                <option key={s} value={s}>{s}</option>
              ))}
            </select>
          </div>
          <div>
            <label htmlFor="source" className="block text-sm font-medium text-gray-700">Source</label>
            <input
              type="text"
              id="source"
              value={source}
              onChange={(e) => setSource(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="notes" className="block text-sm font-medium text-gray-700">Notes</label>
            <textarea
              id="notes"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              rows="3"
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            ></textarea>
          </div>

          {/* New Reminder Section */}
          <div className="col-span-full border-t pt-4 mt-4">
            <h4 className="text-md font-semibold text-gray-700 mb-2">Set Reminder</h4>
            <div>
              <label htmlFor="reminderDate" className="block text-sm font-medium text-gray-700">Reminder Date</label>
              <input
                type="date"
                id="reminderDate"
                value={reminderDate}
                onChange={(e) => setReminderDate(e.target.value)}
                className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              />
            </div>
            <div className="mt-4">
              <label htmlFor="reminderNotes" className="block text-sm font-medium text-gray-700">Reminder Notes</label>
              <textarea
                id="reminderNotes"
                value={reminderNotes}
                onChange={(e) => setReminderNotes(e.target.value)}
                rows="2"
                className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
                placeholder="e.g., Follow up on proposal"
              ></textarea>
            </div>
          </div>

          {/* Document Upload Section */}
          <div className="md:col-span-2">
            <h4 className="text-md font-semibold text-gray-700 mt-4 mb-2">Documents (Max {MAX_DOCUMENTS} PDFs/Images)</h4>
            <p className="text-sm text-red-600 mb-2">
              Note: Actual file upload to cloud storage is not supported in this environment. Only file names are recorded.
            </p>
            {documents.map((doc, index) => (
              <div key={index} className="flex space-x-2 mb-2 items-center bg-gray-100 p-2 rounded-md">
                <span className="flex-1 text-sm text-gray-700 truncate">{doc.name}</span>
                <button
                  type="button"
                  onClick={() => handleRemoveDocument(index)}
                  className="p-1 bg-red-500 hover:bg-red-600 text-white rounded-md text-xs"
                  title="Remove Document"
                >
                  X
                </button>
              </div>
            ))}
            {documents.length < MAX_DOCUMENTS && (
              <label className="block mt-2">
                <input
                  type="file"
                  accept="application/pdf,image/*" // Restrict to PDF and images
                  onChange={handleFileChange}
                  className="block w-full text-sm text-gray-500
                    file:mr-4 file:py-2 file:px-4
                    file:rounded-full file:border-0
                    file:text-sm file:font-semibold
                    file:bg-blue-50 file:text-blue-700
                    hover:file:bg-blue-100"
                />
              </label>
            )}
          </div>

          <div className="flex justify-end space-x-3 mt-6 md:col-span-2">
            <button
              type="button"
              onClick={onClose}
              className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
            >
              Cancel
            </button>
            <button
              type="submit"
              className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
            >
              {initialData ? 'Update Lead' : 'Add Lead'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

// Lead Details Modal Component
const LeadDetailsModal = ({ lead, onClose, onEdit, onDelete, documents }) => (
  <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
    <div className="bg-white rounded-lg shadow-xl w-full max-w-md p-6 max-h-[90vh] overflow-y-auto">
      <h3 className="text-xl font-bold text-gray-800 mb-4 border-b pb-2">Lead Details</h3>
      <div className="space-y-3 text-gray-700">
        <p><strong>Name:</strong> {lead.name}</p>
        <p><strong>Company:</strong> {lead.company}</p>
        <p><strong>Email:</strong> {lead.email || 'N/A'}</p>
        <p><strong>Phone:</strong> {lead.phone || 'N/A'}</p>
        <p><strong>Status:</strong> <LeadStatusBadge status={lead.status} /></p>
        <p><strong>Source:</strong> {lead.source || 'N/A'}</p>
        <p><strong>Notes:</strong> {lead.notes || 'N/A'}</p>

        {/* Reminder Details */}
        <h4 className="text-md font-semibold text-gray-700 mt-4 mb-2 border-t pt-2">Reminder</h4>
        {lead.reminderDate ? (
          <div>
            <p><strong>Due Date:</strong> {new Date(lead.reminderDate).toLocaleDateString()}</p>
            <p><strong>Notes:</strong> {lead.reminderNotes || 'N/A'}</p>
            <p><strong>Status:</strong> {lead.reminderCompleted ? 'Completed' : 'Pending'}</p>
          </div>
        ) : (
          <p className="text-gray-500 text-sm">No reminder set for this lead.</p>
        )}

        <p><strong>Created At:</strong> {lead.createdAt?.toDate().toLocaleString() || 'N/A'}</p>
        <p><strong>Last Updated:</strong> {lead.updatedAt?.toDate().toLocaleString() || 'N/A'}</p>


        <h4 className="text-md font-semibold text-gray-700 mt-4 mb-2 border-t pt-2">Associated Documents</h4>
        {documents.length > 0 ? (
          <ul className="list-disc pl-5">
            {documents.map(doc => (
              <li key={doc.id} className="text-gray-700">
                {doc.name} (File not stored)
              </li>
            ))}
          </ul>
        ) : (
          <p className="text-gray-500 text-sm">No documents linked.</p>
        )}
        <p className="text-sm text-red-600 mt-2">
          Note: These are file names from your local device; actual file content is not stored in the cloud.
        </p>
      </div>
      <div className="flex justify-end space-x-3 mt-6">
        <button
          type="button"
          onClick={onClose}
          className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
        >
          Close
        </button>
        <button
          type="button"
          onClick={onEdit}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
        >
          Edit
        </button>
        <button
          type="button"
          onClick={onDelete}
          className="bg-red-600 hover:bg-red-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
        >
          Delete
        </button>
      </div>
    </div>
  </div>
);


// Reusable Sales Progress Page Component
const SalesProgressPage = ({ countryFilter, statusFilter, title }) => {
  const { db, appId, userId } = useContext(AuthContext);
  const [projects, setProjects] = useState([]);
  const [showAddProjectModal, setShowAddProjectModal] = useState(false);
  const [editingProject, setEditingProject] = useState(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
  const [projectToDelete, setProjectToDelete] = useState(null);
  const [selectedPriorityFilter, setSelectedPriorityFilter] = useState('All');
  const [selectedMilestone, setSelectedMilestone] = useState('All'); // New state for milestone filter
  const [showDetailsModal, setShowDetailsModal] = useState(false);
  const [selectedProjectDetails, setSelectedProjectDetails] = useState(null);
  const [associatedDocuments, setAssociatedDocuments] = useState([]);

  useEffect(() => {
    if (!db || !userId) return;

    const projectsCollectionRef = collection(db, `artifacts/${appId}/public/data/projects`);
    let q = query(projectsCollectionRef, orderBy('createdAt', 'desc'));

    // Apply filters based on props
    if (countryFilter) {
      q = query(q, where('country', '==', countryFilter), where('status', 'in', ['Active', 'Completed', 'Cancelled']));
    } else if (statusFilter) {
      q = query(q, where('status', '==', statusFilter));
    } else {
        q = query(q, where('status', 'in', ['Active', 'Deferred', 'Completed', 'Cancelled']));
    }

    const unsubscribe = onSnapshot(q, (snapshot) => {
      let projectsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));

      // Client-side filter by selected milestone
      if (selectedMilestone !== 'All') {
        projectsData = projectsData.filter(project => project[selectedMilestone]);
      }

      // Client-side filter by priority if a specific filter is selected
      if (selectedPriorityFilter !== 'All') {
        projectsData = projectsData.filter(project => project.priorityLevel === selectedPriorityFilter);
      }

      // Custom client-side sorting based on selectedPriorityFilter
      projectsData.sort((a, b) => {
        const priorityOrder = { 'High': 1, 'Medium': 2, 'Low': 3 };
        const aPriorityValue = priorityOrder[a.priorityLevel] || 99;
        const bPriorityValue = priorityOrder[b.priorityLevel] || 99;

        if (selectedPriorityFilter === 'High') {
          if (aPriorityValue !== bPriorityValue) return aPriorityValue - bPriorityValue;
        } else if (selectedPriorityFilter === 'Low') {
          const lowPriorityOrder = { 'Low': 1, 'Medium': 2, 'High': 3 };
          const aLowPriorityValue = lowPriorityOrder[a.priorityLevel] || 99;
          const bLowPriorityValue = lowPriorityOrder[b.priorityLevel] || 99;
          if (aLowPriorityValue !== bLowPriorityValue) return aLowPriorityValue - bLowPriorityValue;
        }

        return (b.createdAt?.toDate() || 0) - (a.createdAt?.toDate() || 0);
      });

      setProjects(projectsData);
    }, (error) => console.error("Error fetching projects:", error));

    return () => unsubscribe();
  }, [db, appId, userId, selectedPriorityFilter, countryFilter, statusFilter, selectedMilestone]); // Add selectedMilestone to dependencies

  // Fetch documents associated with a project
  useEffect(() => {
    if (!db || !selectedProjectDetails?.id) {
      setAssociatedDocuments([]);
      return;
    }

    const documentsCollectionRef = collection(db, `artifacts/${appId}/public/data/documents`);
    const q = query(documentsCollectionRef, where("associatedId", "==", selectedProjectDetails.id), where("associatedCollection", "==", "projects"));

    const unsubscribeDocs = onSnapshot(q, (snapshot) => {
      const docsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setAssociatedDocuments(docsData);
    }, (error) => console.error("Error fetching associated documents:", error));

    return () => unsubscribeDocs();
  }, [db, appId, selectedProjectDetails?.id]);

  const addProject = async (projectData, documents) => {
    try {
      const docRef = await addDoc(collection(db, `artifacts/${appId}/public/data/projects`), {
        ...projectData,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        createdBy: userId,
      });
      for (const docItem of documents) {
        if (docItem.name) { // Only checking for name now
          await addDoc(collection(db, `artifacts/${appId}/public/data/documents`), {
            name: docItem.name,
            associatedId: docRef.id,
            associatedCollection: 'projects',
            uploadedBy: userId,
            createdAt: serverTimestamp(),
          });
        }
      }
      setShowAddProjectModal(false);
    } catch (e) {
      console.error("Error adding project:", e);
    }
  };

  const updateProject = async (id, updatedFields, documents) => {
    try {
      const projectDocRef = doc(db, `artifacts/${appId}/public/data/projects`, id);
      await updateDoc(projectDocRef, {
        ...updatedFields,
        updatedAt: serverTimestamp(),
        updatedBy: userId,
      });

      const documentsCollectionRef = collection(db, `artifacts/${appId}/public/data/documents`);
      const existingDocsQuery = query(documentsCollectionRef, where("associatedId", "==", id), where("associatedCollection", "==", "projects"));
      const existingDocsSnap = await getDocs(existingDocsQuery);

      for (const docSnap of existingDocsSnap.docs) {
          await deleteDoc(doc(db, `artifacts/${appId}/public/data/documents`, docSnap.id));
      }

      for (const docItem of documents) {
          if (docItem.name) { // Only checking for name now
              await addDoc(collection(db, `artifacts/${appId}/public/data/documents`), {
                  name: docItem.name,
                  associatedId: id,
                  associatedCollection: 'projects',
                  uploadedBy: userId,
                  createdAt: serverTimestamp(),
              });
          }
      }
      setEditingProject(null);
      setShowAddProjectModal(false);
      setShowDetailsModal(false);
    } catch (e) {
      console.error("Error updating project:", e);
    }
  };

  const handleDeleteClick = (id) => {
    setProjectToDelete(id);
    setShowDeleteConfirm(true);
  };

  const confirmDeleteProject = async () => {
    try {
      const projectDocRef = doc(db, `artifacts/${appId}/public/data/projects`, projectToDelete);
      await deleteDoc(projectDocRef);

      const documentsCollectionRef = collection(db, `artifacts/${appId}/public/data/documents`);
      const q = query(documentsCollectionRef, where("associatedId", "==", projectToDelete), where("associatedCollection", "==", "projects"));
      const querySnapshot = await getDocs(q);
      for (const docSnap of querySnapshot.docs) {
        await deleteDoc(doc(db, `artifacts/${appId}/public/data/documents`, docSnap.id));
      }

      console.log("Project and associated documents successfully deleted!");
    } catch (e) {
      console.error("Error deleting project:", e);
    } finally {
      setShowDeleteConfirm(false);
      setProjectToDelete(null);
    }
  };

  const cancelDeleteConfirm = () => {
    setShowDeleteConfirm(false);
    setProjectToDelete(null);
  };

  const handleEditClick = (project) => {
    setEditingProject(project);
    setShowAddProjectModal(true);
    setShowDetailsModal(false);
  };

  const handleViewDetailsClick = (project) => {
    setSelectedProjectDetails(project);
    setShowDetailsModal(true);
  };

  const filteredProjects = projects.filter(project =>
    project.projectName.toLowerCase().includes(searchTerm.toLowerCase()) ||
    (project.contactDetails && project.contactDetails.toLowerCase().includes(searchTerm.toLowerCase())) ||
    (project.salesPerson && project.salesPerson.toLowerCase().includes(searchTerm.toLowerCase())) ||
    (project.priorityLevel && project.priorityLevel.toLowerCase().includes(searchTerm.toLowerCase())) ||
    (project.address && project.address.toLowerCase().includes(searchTerm.toLowerCase())) ||
    (project.area && project.area.toLowerCase().includes(searchTerm.toLowerCase()))
  );

  const CheckMark = ({ isChecked }) => (
    <span className="text-xl">
      {isChecked ? '✅' : '❌'}
    </span>
  );

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">{title}</h2>
      <div className="flex flex-col md:flex-row justify-between items-center mb-6 space-y-4 md:space-y-0 md:space-x-4">
        <input
          type="text"
          placeholder="Search projects..."
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/4 focus:ring-blue-500 focus:border-blue-500"
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
        />
        <select
          value={selectedPriorityFilter}
          onChange={(e) => setSelectedPriorityFilter(e.target.value)}
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/4 focus:ring-blue-500 focus:border-blue-500"
        >
          <option value="All">All Priorities</option>
          <option value="High">High</option>
          <option value="Medium">Medium</option>
          <option value="Low">Low</option>
        </select>
        {/* New Milestone Filter Dropdown */}
        <select
          value={selectedMilestone}
          onChange={(e) => setSelectedMilestone(e.target.value)}
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/4 focus:ring-blue-500 focus:border-blue-500"
        >
          <option value="All">All Milestones</option>
          <option value="leadsGenerated">Leads Generated</option>
          <option value="billsAnalysisDesign">Bills Analysis</option>
          <option value="presentationCompleted">Presentation</option>
          <option value="dataLoggingCompleted">Data Logging</option>
          <option value="commercialAgreementPPA">PPA</option>
          <option value="fundingSecured">Funding</option>
        </select>
        <button
          onClick={() => { setEditingProject(null); setShowAddProjectModal(true); }}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-300 ease-in-out transform hover:scale-105 w-full md:w-auto"
        >
          Add New Project
        </button>
      </div>

      <div className="overflow-x-auto">
        <table className="min-w-full bg-white rounded-lg shadow-sm text-sm table-fixed w-full">
          <thead className="bg-gray-200">
            <tr>
              <th className="p-2 text-left font-semibold text-gray-600 w-[150px]">Project Name</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[200px]">Address</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[100px]">Area</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[100px]">Solar (KWp)</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[100px]">BESS (KWh)</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[150px]">Contact Details</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[120px]">Contract Type</th>
              <th className="p-2 text-center font-semibold text-gray-600 w-[80px]">Leads Gen.</th>
              <th className="p-2 text-center font-semibold text-gray-600 w-[80px]">Analysis</th>
              <th className="p-2 text-center font-semibold text-gray-600 w-[80px]">Present.</th>
              <th className="p-2 text-center font-semibold text-gray-600 w-[80px]">Logging</th>
              <th className="p-2 text-center font-semibold text-gray-600 w-[80px]">PPA</th>
              <th className="p-2 text-center font-semibold text-gray-600 w-[80px]">Funding</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[120px]">Sales Person</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[120px]">Date Presented</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[100px]">Priority</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[200px]">Notes</th>
              <th className="p-2 text-left font-semibold text-gray-600 w-[100px]">Actions</th>
            </tr>
          </thead>
          <tbody>
            {filteredProjects.length > 0 ? (
              filteredProjects.map(project => (
                <tr key={project.id} className="border-b border-gray-200 hover:bg-gray-50">
                  <td className="py-3 px-2 truncate" title={project.projectName}>{project.projectName}</td>
                  <td className="py-3 px-2 truncate" title={project.address}>{project.address || 'N/A'}</td>
                  <td className="py-3 px-2 truncate" title={project.area}>{project.area || 'N/A'}</td>
                  <td className="py-3 px-2">{project.solarKWp || 'N/A'}</td>
                  <td className="py-3 px-2">{project.bessKWh || 'N/A'}</td>
                  <td className="py-3 px-2 truncate" title={project.contactDetails}>{project.contactDetails || 'N/A'}</td>
                  <td className="py-3 px-2 truncate" title={project.contractType}>{project.contractType || 'N/A'}</td>
                  <td className="py-3 px-2 text-center"><CheckMark isChecked={project.leadsGenerated} /></td>
                  <td className="py-3 px-2 text-center"><CheckMark isChecked={project.billsAnalysisDesign} /></td>
                  <td className="py-3 px-2 text-center"><CheckMark isChecked={project.presentationCompleted} /></td>
                  <td className="py-3 px-2 text-center"><CheckMark isChecked={project.dataLoggingCompleted} /></td>
                  <td className="py-3 px-2 text-center"><CheckMark isChecked={project.commercialAgreementPPA} /></td>
                  <td className="py-3 px-2 text-center"><CheckMark isChecked={project.fundingSecured} /></td>
                  <td className="py-3 px-2 truncate" title={project.salesPerson}>{project.salesPerson || 'N/A'}</td>
                  <td className="py-3 px-2">{project.presentationDate || 'N/A'}</td>
                  <td className="py-3 px-2">{project.priorityLevel || 'N/A'}</td>
                  <td className="py-3 px-2 truncate" title={project.notes}>{project.notes || 'N/A'}</td>
                  <td className="py-3 px-2 flex space-x-2">
                    <button
                      onClick={() => handleViewDetailsClick(project)}
                      className="text-gray-600 hover:text-gray-800 transition duration-150 ease-in-out"
                      title="View Details"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path d="M10 12a2 2 0 100-4 2 2 0 000 4z" />
                        <path fillRule="evenodd" d="M.458 10C1.732 5.943 5.522 3 10 3s8.268 2.943 9.542 7c-1.274 4.057-5.064 7-9.542 7S1.732 14.057.458 10zM14 10a4 4 0 11-8 0 4 4 0 018 0z" clipRule="evenodd" />
                      </svg>
                    </button>
                    <button
                      onClick={() => handleEditClick(project)}
                      className="text-blue-600 hover:text-blue-800 transition duration-150 ease-in-out"
                      title="Edit Project"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path d="M13.586 3.586a2 2 0 112.828 2.828l-.793.793-2.828-2.828.793-.793zm-3.646 3.646l-6 6V17h5l6-6-2.828-2.828z" />
                      </svg>
                    </button>
                    <button
                      onClick={() => handleDeleteClick(project.id)}
                      className="text-red-600 hover:text-red-800 transition duration-150 ease-in-out"
                      title="Delete Project"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path fillRule="evenodd" d="M9 2a1 1 0 00-.894.553L7.382 4H4a1 1 0 000 2v10a2 2 0 002 2h8a2 2 0 002-2V6a1 1 0 100-2h-3.382l-.724-1.447A1 1 0 0011 2H9zM7 8a1 1 0 012 0v6a1 1 0 11-2 0V8zm5-1a1 1 0 00-1 1v6a1 1 0 102 0V8a1 1 0 00-1-1z" clipRule="evenodd" />
                      </svg>
                    </button>
                  </td>
                </tr>
              ))
            ) : (
              <tr>
                <td colSpan="18" className="py-4 px-4 text-center text-gray-500">No projects found.</td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {showAddProjectModal && (
        <ProjectModal
          onClose={() => setShowAddProjectModal(false)}
          onSubmit={editingProject ? updateProject : addProject}
          initialData={editingProject}
          associatedDocuments={associatedDocuments}
        />
      )}
      {showDetailsModal && selectedProjectDetails && (
        <ProjectDetailsModal
          project={selectedProjectDetails}
          onClose={() => setShowDetailsModal(false)}
          onEdit={() => handleEditClick(selectedProjectDetails)}
          onDelete={() => handleDeleteClick(selectedProjectDetails.id)}
          documents={associatedDocuments}
        />
      )}
      {showDeleteConfirm && (
        <ConfirmationModal
          message="Are you sure you want to delete this project?"
          onConfirm={confirmDeleteProject}
          onCancel={cancelDeleteConfirm}
        />
      )}
    </section>
  );
};


// Project Add/Edit Modal (formerly OpportunityModal)
const ProjectModal = ({ onClose, onSubmit, initialData, associatedDocuments = [] }) => {
  const [projectName, setProjectName] = useState(initialData?.projectName || '');
  const [address, setAddress] = useState(initialData?.address || '');
  const [area, setArea] = useState(initialData?.area || '');
  const [country, setCountry] = useState(initialData?.country || '');
  const [solarKWp, setSolarKWp] = useState(initialData?.solarKWp || '');
  const [bessKWh, setBessKWh] = useState(initialData?.bessKWh || '');
  const [contactDetails, setContactDetails] = useState(initialData?.contactDetails || '');
  const [contractType, setContractType] = useState(initialData?.contractType || '');
  const [leadsGenerated, setLeadsGenerated] = useState(initialData?.leadsGenerated || false);
  const [billsAnalysisDesign, setBillsAnalysisDesign] = useState(initialData?.billsAnalysisDesign || false);
  const [presentationCompleted, setPresentationCompleted] = useState(initialData?.presentationCompleted || false);
  const [presentationDate, setPresentationDate] = useState(initialData?.presentationDate || '');
  const [dataLoggingCompleted, setDataLoggingCompleted] = useState(initialData?.dataLoggingCompleted || false);
  const [commercialAgreementPPA, setCommercialAgreementPPA] = useState(initialData?.commercialAgreementPPA || false);
  const [fundingSecured, setFundingSecured] = useState(initialData?.fundingSecured || false);
  const [priorityLevel, setPriorityLevel] = useState(initialData?.priorityLevel || 'Medium');
  const [salesPerson, setSalesPerson] = useState(initialData?.salesPerson || '');
  const [status, setStatus] = useState(initialData?.status || 'Active');
  const [notes, setNotes] = useState(initialData?.notes || '');
  const [documents, setDocuments] = useState(initialData ? [...associatedDocuments] : []);
  const MAX_DOCUMENTS = 10;

  const countryOptions = [
    'South Africa',
    'Zambia',
    'Botswana',
    'Namibia',
    'Zanzibar',
  ];

  const handleFileChange = (e, index) => {
    const file = e.target.files[0];
    if (file) {
      if (documents.length >= MAX_DOCUMENTS && !initialData) { // Prevent adding more if already at limit and not editing existing
        // alert(`You can upload a maximum of ${MAX_DOCUMENTS} documents.`);
        return;
      }

      const updatedDocuments = [...documents];
      if (index !== undefined) {
        updatedDocuments[index] = { name: file.name, originalFile: file };
      } else {
        updatedDocuments.push({ name: file.name, originalFile: file });
      }
      setDocuments(updatedDocuments);
      e.target.value = ''; // Clear the input so same file can be selected again
    }
  };

  const handleRemoveDocument = (index) => {
    const updatedDocuments = documents.filter((_, i) => i !== index);
    setDocuments(updatedDocuments);
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    const projectData = {
      projectName,
      address,
      area,
      country,
      solarKWp: parseFloat(solarKWp) || null,
      bessKWh: parseFloat(bessKWh) || null,
      contactDetails,
      contractType,
      leadsGenerated,
      billsAnalysisDesign,
      presentationCompleted,
      presentationDate: presentationCompleted ? presentationDate : '',
      dataLoggingCompleted,
      commercialAgreementPPA,
      fundingSecured,
      priorityLevel,
      salesPerson,
      status,
      notes
    };
    const documentsToSave = documents.map(doc => ({ name: doc.name }));

    if (initialData) {
      onSubmit(initialData.id, projectData, documentsToSave);
    } else {
      onSubmit(projectData, documentsToSave);
    }
  };

  return (
    <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
      <div className="bg-white rounded-lg shadow-xl w-full max-w-lg p-6 max-h-[90vh] overflow-y-auto">
        <h3 className="text-xl font-bold text-gray-800 mb-4 border-b pb-2">{initialData ? 'Edit Project' : 'Add New Project'}</h3>
        <form onSubmit={handleSubmit} className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label htmlFor="projectName" className="block text-sm font-medium text-gray-700">Project Name</label>
            <input
              type="text"
              id="projectName"
              value={projectName}
              onChange={(e) => setProjectName(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            />
          </div>
          <div>
            <label htmlFor="priorityLevel" className="block text-sm font-medium text-gray-700">Priority Level</label>
            <select
              id="priorityLevel"
              value={priorityLevel}
              onChange={(e) => setPriorityLevel(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            >
              <option value="High">High</option>
              <option value="Medium">Medium</option>
              <option value="Low">Low</option>
            </select>
          </div>
          <div>
            <label htmlFor="address" className="block text-sm font-medium text-gray-700">Address</label>
            <input
              type="text"
              id="address"
              value={address}
              onChange={(e) => setAddress(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              placeholder="e.g., 123 Main St"
            />
          </div>
          <div>
            <label htmlFor="area" className="block text-sm font-medium text-gray-700">Area</label>
            <input
              type="text"
              id="area"
              value={area}
              onChange={(e) => setArea(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              placeholder="e.g., City, State"
            />
          </div>
          <div>
            <label htmlFor="country" className="block text-sm font-medium text-gray-700">Country</label>
            <select
              id="country"
              value={country}
              onChange={(e) => setCountry(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            >
              <option value="">Select Country</option>
              {countryOptions.map((opt) => (
                <option key={opt} value={opt}>{opt}</option>
              ))}
            </select>
          </div>
          <div>
            <label htmlFor="status" className="block text-sm font-medium text-gray-700">Status</label>
            <select
              id="status"
              value={status}
              onChange={(e) => setStatus(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            >
              <option value="Active">Active</option>
              <option value="Deferred">Deferred</option>
              <option value="Completed">Completed</option>
              <option value="Cancelled">Cancelled</option>
            </select>
          </div>
          <div>
            <label htmlFor="solarKWp" className="block text-sm font-medium text-gray-700">Solar (KWp)</label>
            <input
              type="number"
              id="solarKWp"
              value={solarKWp}
              onChange={(e) => setSolarKWp(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              min="0"
            />
          </div>
          <div>
            <label htmlFor="bessKWh" className="block text-sm font-medium text-gray-700">BESS (KWh)</label>
            <input
              type="number"
              id="bessKWh"
              value={bessKWh}
              onChange={(e) => setBessKWh(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              min="0"
            />
          </div>
          <div>
            <label htmlFor="contactDetails" className="block text-sm font-medium text-gray-700">Contact Details</label>
            <input
              type="text"
              id="contactDetails"
              value={contactDetails}
              onChange={(e) => setContactDetails(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              placeholder="Name, Phone, Email"
            />
          </div>
          <div>
            <label htmlFor="contractType" className="block text-sm font-medium text-gray-700">Contract Type</label>
            <input
              type="text"
              id="contractType"
              value={contractType}
              onChange={(e) => setContractType(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              placeholder="e.g., PPA, Lease, Cash"
            />
          </div>

          {/* Checkboxes for progress steps */}
          <div className="flex items-center space-x-2">
            <input
              type="checkbox"
              id="leadsGenerated"
              checked={leadsGenerated}
              onChange={(e) => setLeadsGenerated(e.target.checked)}
              className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
            />
            <label htmlFor="leadsGenerated" className="text-sm font-medium text-gray-700">Leads Generated</label>
          </div>
          <div className="flex items-center space-x-2">
            <input
              type="checkbox"
              id="billsAnalysisDesign"
              checked={billsAnalysisDesign}
              onChange={(e) => setBillsAnalysisDesign(e.target.checked)}
              className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
            />
            <label htmlFor="billsAnalysisDesign" className="text-sm font-medium text-gray-700">Bills Analysis & Design</label>
          </div>
          <div className="flex items-center space-x-2">
            <input
              type="checkbox"
              id="presentationCompleted"
              checked={presentationCompleted}
              onChange={(e) => setPresentationCompleted(e.target.checked)}
              className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
            />
            <label htmlFor="presentationCompleted" className="text-sm font-medium text-gray-700">Presentation Completed</label>
          </div>
          {presentationCompleted && (
            <div>
              <label htmlFor="presentationDate" className="block text-sm font-medium text-gray-700">Date Presented</label>
              <input
                type="date"
                id="presentationDate"
                value={presentationDate}
                onChange={(e) => setPresentationDate(e.target.value)}
                className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              />
            </div>
          )}
          <div className="flex items-center space-x-2">
            <input
              type="checkbox"
              id="dataLoggingCompleted"
              checked={dataLoggingCompleted}
              onChange={(e) => setDataLoggingCompleted(e.target.checked)}
              className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
            />
            <label htmlFor="dataLoggingCompleted" className="text-sm font-medium text-gray-700">Data Logging</label>
          </div>
          <div className="flex items-center space-x-2">
            <input
              type="checkbox"
              id="commercialAgreementPPA"
              checked={commercialAgreementPPA}
              onChange={(e) => setCommercialAgreementPPA(e.target.checked)}
              className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
            />
            <label htmlFor="commercialAgreementPPA" className="text-sm font-medium text-gray-700">Commercial Agreement (PPA)</label>
          </div>
          <div className="flex items-center space-x-2">
            <input
              type="checkbox"
              id="fundingSecured"
              checked={fundingSecured}
              onChange={(e) => setFundingSecured(e.target.checked)}
              className="h-4 w-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
            />
            <label htmlFor="fundingSecured" className="text-sm font-medium text-gray-700">Funding Secured</label>
          </div>

          <div>
            <label htmlFor="salesPerson" className="block text-sm font-medium text-gray-700">Sales Person</label>
            <input
              type="text"
              id="salesPerson"
              value={salesPerson}
              onChange={(e) => setSalesPerson(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div className="md:col-span-2">
            <label htmlFor="notes" className="block text-sm font-medium text-gray-700">Notes</label>
            <textarea
              id="notes"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              rows="3"
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            ></textarea>
          </div>

          {/* Document Upload Section */}
          <div className="md:col-span-2">
            <h4 className="text-md font-semibold text-gray-700 mt-4 mb-2">Documents (Max {MAX_DOCUMENTS} PDFs/Images)</h4>
            <p className="text-sm text-red-600 mb-2">
              Note: Actual file upload to cloud storage is not supported in this environment. Only file names are recorded.
            </p>
            {documents.map((doc, index) => (
              <div key={index} className="flex space-x-2 mb-2 items-center bg-gray-100 p-2 rounded-md">
                <span className="flex-1 text-sm text-gray-700 truncate">{doc.name}</span>
                <button
                  type="button"
                  onClick={() => handleRemoveDocument(index)}
                  className="p-1 bg-red-500 hover:bg-red-600 text-white rounded-md text-xs"
                  title="Remove Document"
                >
                  X
                </button>
              </div>
            ))}
            {documents.length < MAX_DOCUMENTS && (
              <label className="block mt-2">
                <input
                  type="file"
                  accept="application/pdf,image/*" // Restrict to PDF and images
                  onChange={handleFileChange}
                  className="block w-full text-sm text-gray-500
                    file:mr-4 file:py-2 file:px-4
                    file:rounded-full file:border-0
                    file:text-sm file:font-semibold
                    file:bg-blue-50 file:text-blue-700
                    hover:file:bg-blue-100"
                />
              </label>
            )}
          </div>


          <div className="flex justify-end space-x-3 mt-6 md:col-span-2">
            <button
              type="button"
              onClick={onClose}
              className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
            >
              Cancel
            </button>
            <button
              type="submit"
              className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
            >
              {initialData ? 'Update Project' : 'Add Project'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

// Project Details Modal Component
const ProjectDetailsModal = ({ project, onClose, onEdit, onDelete, documents }) => (
  <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
    <div className="bg-white rounded-lg shadow-xl w-full max-w-lg p-6 max-h-[90vh] overflow-y-auto">
      <h3 className="text-xl font-bold text-gray-800 mb-4 border-b pb-2">Project Details</h3>
      <div className="grid grid-cols-1 md:grid-cols-2 gap-3 text-gray-700">
        <p><strong>Project Name:</strong> {project.projectName}</p>
        <p><strong>Priority:</strong> {project.priorityLevel || 'N/A'}</p>
        <p><strong>Address:</strong> {project.address || 'N/A'}</p>
        <p><strong>Area:</strong> {project.area || 'N/A'}</p>
        <p><strong>Country:</strong> {project.country || 'N/A'}</p>
        <p><strong>Status:</strong> {project.status || 'N/A'}</p>
        <p><strong>Solar (KWp):</strong> {project.solarKWp || 'N/A'}</p>
        <p><strong>BESS (KWh):</strong> {project.bessKWh || 'N/A'}</p>
        <p className="md:col-span-2"><strong>Contact Details:</strong> {project.contactDetails || 'N/A'}</p>
        <p><strong>Contract Type:</strong> {project.contractType || 'N/A'}</p>
        <p><strong>Sales Person:</strong> {project.salesPerson || 'N/A'}</p>
        <p className="md:col-span-2"><strong>Notes:</strong> {project.notes || 'N/A'}</p>
        <p className="md:col-span-2"><strong>Created At:</strong> {project.createdAt?.toDate().toLocaleString() || 'N/A'}</p>
        <p className="md:col-span-2"><strong>Last Updated:</strong> {project.updatedAt?.toDate().toLocaleString() || 'N/A'}</p>

        <h4 className="text-md font-semibold text-gray-700 mt-4 mb-2 md:col-span-2 border-t pt-2">Progress Milestones</h4>
        <ul className="list-disc pl-5 md:col-span-2">
          <li>Leads Generated: {project.leadsGenerated ? '✅' : '❌'}</li>
          <li>Bills Analysis & Design: {project.billsAnalysisDesign ? '✅' : '❌'}</li>
          <li>Presentation Completed: {project.presentationCompleted ? '✅' : '❌'} {project.presentationDate ? `(${project.presentationDate})` : ''}</li>
          <li>Data Logging: {project.dataLoggingCompleted ? '✅' : '❌'}</li>
          <li>Commercial Agreement (PPA): {project.commercialAgreementPPA ? '✅' : '❌'}</li>
          <li>Funding Secured: {project.fundingSecured ? '✅' : '❌'}</li>
        </ul>

        <h4 className="text-md font-semibold text-gray-700 mt-4 mb-2 md:col-span-2 border-t pt-2">Associated Documents</h4>
        {documents.length > 0 ? (
          <ul className="list-disc pl-5 md:col-span-2">
            {documents.map(doc => (
              <li key={doc.id} className="text-gray-700">
                {doc.name} (File not stored)
              </li>
            ))}
          </ul>
        ) : (
          <p className="text-gray-500 text-sm md:col-span-2">No documents linked.</p>
        )}
        <p className="text-sm text-red-600 mt-2 md:col-span-2">
          Note: These are file names from your local device; actual file content is not stored in the cloud.
        </p>
      </div>
      <div className="flex justify-end space-x-3 mt-6">
        <button
          type="button"
          onClick={onClose}
          className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
        >
          Close
        </button>
        <button
          type="button"
          onClick={onEdit}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
        >
          Edit
        </button>
        <button
          type="button"
          onClick={onDelete}
          className="bg-red-600 hover:bg-red-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
        >
          Delete
        </button>
      </div>
    </div>
  </div>
);


// Contacts Page Component
const ContactsPage = () => {
  const { db, appId, userId } = useContext(AuthContext);
  const [contacts, setContacts] = useState([]);
  const [showAddContactModal, setShowAddContactModal] = useState(false);
  const [editingContact, setEditingContact] = useState(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
  const [contactToDelete, setContactToDelete] = useState(null);

  useEffect(() => {
    if (!db || !userId) return;

    const contactsCollectionRef = collection(db, `artifacts/${appId}/public/data/contacts`);
    const unsubscribe = onSnapshot(contactsCollectionRef, (snapshot) => {
      const contactsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setContacts(contactsData.sort((a, b) => (b.createdAt?.toDate() || 0) - (a.createdAt?.toDate() || 0)));
    }, (error) => console.error("Error fetching contacts:", error));

    return () => unsubscribe();
  }, [db, appId, userId]);

  const addContact = async (contact) => {
    try {
      await addDoc(collection(db, `artifacts/${appId}/public/data/contacts`), {
        ...contact,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        createdBy: userId,
      });
      setShowAddContactModal(false);
    } catch (e) {
      console.error("Error adding contact:", e);
    }
  };

  const updateContact = async (id, updatedFields) => {
    try {
      const contactDocRef = doc(db, `artifacts/${appId}/public/data/contacts`, id);
      await updateDoc(contactDocRef, {
        ...updatedFields,
        updatedAt: serverTimestamp(),
        updatedBy: userId,
      });
      setEditingContact(null);
      setShowAddContactModal(false);
    } catch (e) {
      console.error("Error updating contact:", e);
    }
  };

  const handleDeleteClick = (id) => {
    setContactToDelete(id);
    setShowDeleteConfirm(true);
  };

  const confirmDeleteContact = async () => {
    try {
      const contactDocRef = doc(db, `artifacts/${appId}/public/data/contacts`, contactToDelete);
      await deleteDoc(contactDocRef);
      console.log("Contact successfully deleted!");
    } catch (e) {
      console.error("Error deleting contact:", e);
    } finally {
      setShowDeleteConfirm(false);
      setContactToDelete(null);
    }
  };

  const cancelDeleteContact = () => {
    setShowDeleteConfirm(false);
    setContactToDelete(null);
  };


  const handleEditClick = (contact) => {
    setEditingContact(contact);
    setShowAddContactModal(true);
  };

  const filteredContacts = contacts.filter(contact =>
    contact.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
    contact.company.toLowerCase().includes(searchTerm.toLowerCase()) ||
    contact.email.toLowerCase().includes(searchTerm.toLowerCase())
  );

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Contact Management</h2>
      <div className="flex flex-col md:flex-row justify-between items-center mb-6 space-y-4 md:space-y-0">
        <input
          type="text"
          placeholder="Search contacts..."
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/3 focus:ring-blue-500 focus:border-blue-500"
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
        />
        <button
          onClick={() => { setEditingContact(null); setShowAddContactModal(true); }}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-300 ease-in-out transform hover:scale-105"
        >
          Add New Contact
        </button>
      </div>

      <div className="overflow-x-auto">
        <table className="min-w-full bg-white rounded-lg shadow-sm">
          <thead className="bg-gray-200">
            <tr>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Name</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Company</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Email</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Phone</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Title</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Actions</th>
            </tr>
          </thead>
          <tbody>
            {filteredContacts.length > 0 ? (
              filteredContacts.map(contact => (
                <tr key={contact.id} className="border-b border-gray-200 hover:bg-gray-50">
                  <td className="py-3 px-4">{contact.name}</td>
                  <td className="py-3 px-4">{contact.company}</td>
                  <td className="py-3 px-4">{contact.email}</td>
                  <td className="py-3 px-4">{contact.phone}</td>
                  <td className="py-3 px-4">{contact.title}</td>
                  <td className="py-3 px-4 flex space-x-2">
                    <button
                      onClick={() => handleEditClick(contact)}
                      className="text-blue-600 hover:text-blue-800 transition duration-150 ease-in-out"
                      title="Edit Contact"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path d="M13.586 3.586a2 2 0 112.828 2.828l-.793.793-2.828-2.828.793-.793zm-3.646 3.646l-6 6V17h5l6-6-2.828-2.828z" />
                      </svg>
                    </button>
                    <button
                      onClick={() => handleDeleteClick(contact.id)}
                      className="text-red-600 hover:text-red-800 transition duration-150 ease-in-out"
                      title="Delete Contact"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path fillRule="evenodd" d="M9 2a1 1 0 00-.894.553L7.382 4H4a1 1 0 000 2v10a2 2 0 002 2h8a2 2 0 002-2V6a1 1 0 100-2h-3.382l-.724-1.447A1 1 0 0011 2H9zM7 8a1 1 0 012 0v6a1 1 0 11-2 0V8zm5-1a1 1 0 00-1 1v6a1 1 0 102 0V8a1 1 0 00-1-1z" clipRule="evenodd" />
                      </svg>
                    </button>
                  </td>
                </tr>
              ))
            ) : (
              <tr>
                <td colSpan="6" className="py-4 px-4 text-center text-gray-500">No contacts found.</td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {showAddContactModal && (
        <ContactModal
          onClose={() => setShowAddContactModal(false)}
          onSubmit={editingContact ? updateContact : addContact}
          initialData={editingContact}
        />
      )}
      {showDeleteConfirm && (
        <ConfirmationModal
          message="Are you sure you want to delete this contact?"
          onConfirm={confirmDeleteContact}
          onCancel={cancelDeleteContact}
        />
      )}
    </section>
  );
};

// Contact Add/Edit Modal
const ContactModal = ({ onClose, onSubmit, initialData }) => {
  const [name, setName] = useState(initialData?.name || '');
  const [company, setCompany] = useState(initialData?.company || '');
  const [email, setEmail] = useState(initialData?.email || '');
  const [phone, setPhone] = useState(initialData?.phone || '');
  const [title, setTitle] = useState(initialData?.title || '');
  const [notes, setNotes] = useState(initialData?.notes || '');

  const handleSubmit = (e) => {
    e.preventDefault();
    const contactData = { name, company, email, phone, title, notes };
    if (initialData) {
      onSubmit(initialData.id, contactData);
    } else {
      onSubmit(contactData);
    }
  };

  return (
    <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
      <div className="bg-white rounded-lg shadow-xl w-full max-w-md p-6">
        <h3 className="text-xl font-bold text-gray-800 mb-4 border-b pb-2">{initialData ? 'Edit Contact' : 'Add New Contact'}</h3>
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="name" className="block text-sm font-medium text-gray-700">Name</label>
            <input
              type="text"
              id="name"
              value={name}
              onChange={(e) => setName(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            />
          </div>
          <div>
            <label htmlFor="company" className="block text-sm font-medium text-gray-700">Company</label>
            <input
              type="text"
              id="company"
              value={company}
              onChange={(e) => setCompany(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="email" className="block text-sm font-medium text-gray-700">Email</label>
            <input
              type="email"
              id="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="phone" className="block text-sm font-medium text-gray-700">Phone</label>
            <input
              type="tel"
              id="phone"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="title" className="block text-sm font-medium text-gray-700">Title</label>
            <input
              type="text"
              id="title"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="notes" className="block text-sm font-medium text-gray-700">Notes</label>
            <textarea
              id="notes"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              rows="3"
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            ></textarea>
          </div>
          <div className="flex justify-end space-x-3 mt-6">
            <button
              type="button"
              onClick={onClose}
              className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
            >
              Cancel
            </button>
            <button
              type="submit"
              className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
            >
              {initialData ? 'Update Contact' : 'Add Contact'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

// Companies Page Component
const CompaniesPage = () => {
  const { db, appId, userId } = useContext(AuthContext);
  const [companies, setCompanies] = useState([]);
  const [areas, setAreas] = useState([]); // State to store available areas
  const [showAddCompanyModal, setShowAddCompanyModal] = useState(false);
  const [editingCompany, setEditingCompany] = useState(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [selectedAreaFilter, setSelectedAreaFilter] = useState('All'); // New state for area filter
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
  const [companyToDelete, setCompanyToDelete] = useState(null);

  useEffect(() => {
    if (!db || !userId) return;

    // Fetch areas for the filter dropdown
    const areasCollectionRef = collection(db, `artifacts/${appId}/public/data/areas`);
    const unsubscribeAreas = onSnapshot(areasCollectionRef, (snapshot) => {
      const areasData = snapshot.docs.map(doc => doc.data().name);
      setAreas(areasData.sort()); // Sort areas alphabetically
    }, (error) => console.error("Error fetching areas:", error));


    const companiesCollectionRef = collection(db, `artifacts/${appId}/public/data/companies`);
    const unsubscribeCompanies = onSnapshot(companiesCollectionRef, (snapshot) => {
      const companiesData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setCompanies(companiesData.sort((a, b) => (b.createdAt?.toDate() || 0) - (a.createdAt?.toDate() || 0)));
    }, (error) => console.error("Error fetching companies:", error));

    return () => {
      unsubscribeAreas();
      unsubscribeCompanies();
    };
  }, [db, appId, userId]);

  const addCompany = async (company) => {
    try {
      await addDoc(collection(db, `artifacts/${appId}/public/data/companies`), {
        ...company,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        createdBy: userId,
      });
      setShowAddCompanyModal(false);
    } catch (e) {
      console.error("Error adding company:", e);
    }
  };

  const updateCompany = async (id, updatedFields) => {
    try {
      const companyDocRef = doc(db, `artifacts/${appId}/public/data/companies`, id);
      await updateDoc(companyDocRef, {
        ...updatedFields,
        updatedAt: serverTimestamp(),
        updatedBy: userId,
      });
      setEditingCompany(null);
      setShowAddCompanyModal(false);
    } catch (e) {
      console.error("Error updating company:", e);
    }
  };

  const handleDeleteClick = (id) => {
    setCompanyToDelete(id);
    setShowDeleteConfirm(true);
  };

  const confirmDeleteCompany = async () => {
    try {
      const companyDocRef = doc(db, `artifacts/${appId}/public/data/companies`, companyToDelete);
      await deleteDoc(companyDocRef);
      console.log("Company successfully deleted!");
    } catch (e) {
      console.error("Error deleting company:", e);
    } finally {
      setShowDeleteConfirm(false);
      setCompanyToDelete(null);
    }
  };

  const cancelDeleteCompany = () => {
    setShowDeleteConfirm(false);
    setCompanyToDelete(null);
  };


  const handleEditClick = (company) => {
    setEditingCompany(company);
    setShowAddCompanyModal(true);
  };

  const filteredCompanies = companies.filter(company => {
    const matchesSearchTerm =
      company.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
      company.industry.toLowerCase().includes(searchTerm.toLowerCase()) ||
      company.website.toLowerCase().includes(searchTerm.toLowerCase()) ||
      (company.area && company.area.toLowerCase().includes(searchTerm.toLowerCase())); // Include area in search

    const matchesAreaFilter =
      selectedAreaFilter === 'All' || company.area === selectedAreaFilter;

    return matchesSearchTerm && matchesAreaFilter;
  });

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Company Management</h2>
      <div className="flex flex-col md:flex-row justify-between items-center mb-6 space-y-4 md:space-y-0">
        <input
          type="text"
          placeholder="Search companies..."
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/3 focus:ring-blue-500 focus:border-blue-500"
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
        />
        {/* New Area Filter */}
        <select
          value={selectedAreaFilter}
          onChange={(e) => setSelectedAreaFilter(e.target.value)}
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/4 focus:ring-blue-500 focus:border-blue-500"
        >
          <option value="All">All Areas</option>
          {areas.map((area, index) => (
            <option key={index} value={area}>{area}</option>
          ))}
        </select>
        <button
          onClick={() => { setEditingCompany(null); setShowAddCompanyModal(true); }}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-300 ease-in-out transform hover:scale-105"
        >
          Add New Company
        </button>
      </div>

      <div className="overflow-x-auto">
        <table className="min-w-full bg-white rounded-lg shadow-sm">
          <thead className="bg-gray-200">
            <tr>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Name</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Industry</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Website</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Phone</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Area</th> {/* New Area Header */}
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Actions</th>
            </tr>
          </thead>
          <tbody>
            {filteredCompanies.length > 0 ? (
              filteredCompanies.map(company => (
                <tr key={company.id} className="border-b border-gray-200 hover:bg-gray-50">
                  <td className="py-3 px-4">{company.name}</td>
                  <td className="py-3 px-4">{company.industry}</td>
                  <td className="py-3 px-4">{company.website}</td>
                  <td className="py-3 px-4">{company.phone}</td>
                  <td className="py-3 px-4">{company.area || 'N/A'}</td> {/* Display Area */}
                  <td className="py-3 px-4 flex space-x-2">
                    <button
                      onClick={() => handleEditClick(company)}
                      className="text-blue-600 hover:text-blue-800 transition duration-150 ease-in-out"
                      title="Edit Company"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path d="M13.586 3.586a2 2 0 112.828 2.828l-.793.793-2.828-2.828.793-.793zm-3.646 3.646l-6 6V17h5l6-6-2.828-2.828z" />
                      </svg>
                    </button>
                    <button
                      onClick={() => handleDeleteClick(company.id)}
                      className="text-red-600 hover:text-red-800 transition duration-150 ease-in-out"
                      title="Delete Company"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path fillRule="evenodd" d="M9 2a1 1 0 00-.894.553L7.382 4H4a1 1 0 000 2v10a2 2 0 002 2h8a2 2 0 002-2V6a1 1 0 100-2h-3.382l-.724-1.447A1 1 0 0011 2H9zM7 8a1 1 0 012 0v6a1 1 0 11-2 0V8zm5-1a1 1 0 00-1 1v6a1 1 0 102 0V8a1 1 0 00-1-1z" clipRule="evenodd" />
                      </svg>
                    </button>
                  </td>
                </tr>
              ))
            ) : (
              <tr>
                <td colSpan="6" className="py-4 px-4 text-center text-gray-500">No companies found.</td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {showAddCompanyModal && (
        <CompanyModal
          onClose={() => setShowAddCompanyModal(false)}
          onSubmit={editingCompany ? updateCompany : addCompany}
          initialData={editingCompany}
          availableAreas={areas} // Pass available areas to the modal
        />
      )}
      {showDeleteConfirm && (
        <ConfirmationModal
          message="Are you sure you want to delete this company?"
          onConfirm={confirmDeleteCompany}
          onCancel={cancelDeleteCompany}
        />
      )}
    </section>
  );
};

// Company Add/Edit Modal
const CompanyModal = ({ onClose, onSubmit, initialData, availableAreas }) => {
  const { db, appId, userId } = useContext(AuthContext); // Access db for adding new areas
  const [name, setName] = useState(initialData?.name || '');
  const [industry, setIndustry] = useState(initialData?.industry || '');
  const [website, setWebsite] = useState(initialData?.website || '');
  const [phone, setPhone] = useState(initialData?.phone || '');
  const [address, setAddress] = useState(initialData?.address || '');
  const [area, setArea] = useState(initialData?.area || ''); // This will be the selected area
  const [notes, setNotes] = useState(initialData?.notes || '');
  const [newAreaName, setNewAreaName] = useState(''); // State for new area input
  const [localAreas, setLocalAreas] = useState(availableAreas); // Use local state to manage areas for dropdown

  useEffect(() => {
      // Update local areas if availableAreas prop changes (e.g., after adding a new area outside this modal)
      setLocalAreas(availableAreas);
  }, [availableAreas]);


  const handleAddNewArea = async () => {
    if (newAreaName.trim() === '') return;
    const normalizedNewArea = newAreaName.trim();
    if (localAreas.includes(normalizedNewArea)) {
      // Using alert for simplicity, replace with MessageBox if needed
      // alert("Area already exists!");
      return;
    }
    try {
        await addDoc(collection(db, `artifacts/${appId}/public/data/areas`), {
            name: normalizedNewArea,
            createdAt: serverTimestamp(),
            createdBy: userId,
        });
        setLocalAreas(prev => [...prev, normalizedNewArea].sort()); // Optimistically update local state
        setArea(normalizedNewArea); // Select the newly added area
        setNewAreaName(''); // Clear the input field
    } catch (e) {
        console.error("Error adding new area:", e);
        // Using alert for simplicity
        // alert("Failed to add new area.");
    }
  };


  const handleSubmit = (e) => {
    e.preventDefault();
    const companyData = { name, industry, website, phone, address, area, notes }; // Include area
    if (initialData) {
      onSubmit(initialData.id, companyData);
    } else {
      onSubmit(companyData);
    }
  };

  return (
    <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
      <div className="bg-white rounded-lg shadow-xl w-full max-w-md p-6">
        <h3 className="text-xl font-bold text-gray-800 mb-4 border-b pb-2">{initialData ? 'Edit Company' : 'Add New Company'}</h3>
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="name" className="block text-sm font-medium text-gray-700">Name</label>
            <input
              type="text"
              id="name"
              value={name}
              onChange={(e) => setName(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            />
          </div>
          <div>
            <label htmlFor="industry" className="block text-sm font-medium text-gray-700">Industry</label>
            <input
              type="text"
              id="industry"
              value={industry}
              onChange={(e) => setIndustry(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="website" className="block text-sm font-medium text-gray-700">Website</label>
            <input
              type="url"
              id="website"
              value={website}
              onChange={(e) => setWebsite(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="phone" className="block text-sm font-medium text-gray-700">Phone</label>
            <input
              type="tel"
              id="phone"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div>
            <label htmlFor="address" className="block text-sm font-medium text-gray-700">Address</label>
            <textarea
              id="address"
              value={address}
              onChange={(e) => setAddress(e.target.value)}
              rows="2"
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            ></textarea>
          </div>
          <div>
            <label htmlFor="area" className="block text-sm font-medium text-gray-700">Area</label>
            <div className="flex space-x-2">
              <select
                id="area"
                value={area}
                onChange={(e) => setArea(e.target.value)}
                className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              >
                <option value="">Select Area</option>
                {localAreas.map((a, index) => (
                  <option key={index} value={a}>{a}</option>
                ))}
              </select>
              {/* Input for adding new area */}
              <input
                type="text"
                value={newAreaName}
                onChange={(e) => setNewAreaName(e.target.value)}
                placeholder="New Area"
                className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              />
              <button
                type="button"
                onClick={handleAddNewArea}
                className="mt-1 bg-green-500 hover:bg-green-600 text-white font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
                title="Add New Area"
              >
                +
              </button>
            </div>
          </div>
          <div>
            <label htmlFor="notes" className="block text-sm font-medium text-gray-700">Notes</label>
            <textarea
              id="notes"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              rows="3"
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            ></textarea>
          </div>
          <div className="flex justify-end space-x-3 mt-6">
            <button
              type="button"
              onClick={onClose}
              className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
            >
              Cancel
            </button>
            <button
              type="submit"
              className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
            >
              {initialData ? 'Update Company' : 'Add Company'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

// Activities Page Component (formerly ActivityLogSection)
const ActivitiesPage = () => {
  const { db, appId, userId } = useContext(AuthContext); // Corrected useContext to AuthContext
  const [activities, setActivities] = useState([]);
  const [showAddActivityModal, setShowAddActivityModal] = useState(false);
  const [editingActivity, setEditingActivity] = useState(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);
  const [activityToDelete, setActivityToDelete] = useState(null);

  useEffect(() => {
    if (!db || !userId) return;

    // Listen for real-time updates on activities
    const activitiesCollectionRef = collection(db, `artifacts/${appId}/public/data/activities`);
    const unsubscribe = onSnapshot(activitiesCollectionRef, (snapshot) => {
      const activitiesData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setActivities(activitiesData.sort((a, b) => (b.activityDate?.toDate() || 0) - (a.activityDate?.toDate() || 0))); // Sort by activity date
    }, (error) => console.error("Error fetching activities:", error));

    return () => unsubscribe(); // Cleanup listener
  }, [db, appId, userId]);

  const addActivity = async (activity) => {
    try {
      await addDoc(collection(db, `artifacts/${appId}/public/data/activities`), {
        ...activity,
        createdAt: serverTimestamp(),
        createdBy: userId,
      });
      setShowAddActivityModal(false);
    } catch (e) {
      console.error("Error adding activity:", e);
    }
  };

  const updateActivity = async (id, updatedFields) => {
    try {
      const activityDocRef = doc(db, `artifacts/${appId}/public/data/activities`, id);
      await updateDoc(activityDocRef, {
        ...updatedFields,
        updatedAt: serverTimestamp(),
        updatedBy: userId,
      });
      setEditingActivity(null);
      setShowAddActivityModal(false);
    } catch (e) {
      console.error("Error updating activity:", e);
    }
  };

  const handleDeleteClick = (id) => {
    setActivityToDelete(id);
    setShowDeleteConfirm(true);
  };

  const confirmDeleteActivity = async () => {
    try {
      const activityDocRef = doc(db, `artifacts/${appId}/public/data/activities`, activityToDelete);
      await deleteDoc(activityDocRef);
      console.log("Activity successfully deleted!");
    } catch (e) {
      console.error("Error deleting activity:", e);
    } finally {
      setShowDeleteConfirm(false);
      setActivityToDelete(null);
    }
  };

  const cancelDeleteActivity = () => {
    setShowDeleteConfirm(false);
    setActivityToDelete(null);
  };

  const handleEditClick = (activity) => {
    setEditingActivity(activity);
    setShowAddActivityModal(true);
  };

  const filteredActivities = activities.filter(activity =>
    activity.description.toLowerCase().includes(searchTerm.toLowerCase()) ||
    activity.type.toLowerCase().includes(searchTerm.toLowerCase()) ||
    activity.associatedWith.toLowerCase().includes(searchTerm.toLowerCase())
  );

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Activity Log</h2>
      <div className="flex flex-col md:flex-row justify-between items-center mb-6 space-y-4 md:space-y-0">
        <input
          type="text"
          placeholder="Search activities..."
          className="p-2 border border-gray-300 rounded-md w-full md:w-1/3 focus:ring-blue-500 focus:border-blue-500"
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
        />
        <button
          onClick={() => { setEditingActivity(null); setShowAddActivityModal(true); }}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-300 ease-in-out transform hover:scale-105"
        >
          Log New Activity
        </button>
      </div>

      <div className="overflow-x-auto">
        <table className="min-w-full bg-white rounded-lg shadow-sm">
          <thead className="bg-gray-200">
            <tr>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Date</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Type</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Associated With</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Description</th>
              <th className="py-3 px-4 text-left text-sm font-semibold text-gray-600">Actions</th>
            </tr>
          </thead>
          <tbody>
            {filteredActivities.length > 0 ? (
              filteredActivities.map(activity => (
                <tr key={activity.id} className="border-b border-gray-200 hover:bg-gray-50">
                  <td className="py-3 px-4">{activity.activityDate || 'N/A'}</td>
                  <td className="py-3 px-4">{activity.type}</td>
                  <td className="py-3 px-4">{activity.associatedWith}</td>
                  <td className="py-3 px-4">{activity.description}</td>
                  <td className="py-3 px-4 flex space-x-2">
                    <button
                      onClick={() => handleEditClick(activity)}
                      className="text-blue-600 hover:text-blue-800 transition duration-150 ease-in-out"
                      title="Edit Activity"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path d="M13.586 3.586a2 2 0 112.828 2.828l-.793.793-2.828-2.828.793-.793zm-3.646 3.646l-6 6V17h5l6-6-2.828-2.828z" />
                      </svg>
                    </button>
                    <button
                      onClick={() => handleDeleteClick(activity.id)}
                      className="text-red-600 hover:text-red-800 transition duration-150 ease-in-out"
                      title="Delete Activity"
                    >
                      <svg xmlns="http://www.w3.org/2000/svg" className="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                        <path fillRule="evenodd" d="M9 2a1 1 0 00-.894.553L7.382 4H4a1 1 0 000 2v10a2 2 0 002 2h8a2 2 0 002-2V6a1 1 0 100-2h-3.382l-.724-1.447A1 1 0 0011 2H9zM7 8a1 1 0 012 0v6a1 1 0 11-2 0V8zm5-1a1 1 0 00-1 1v6a1 1 0 102 0V8a1 1 0 00-1-1z" clipRule="evenodd" />
                      </svg>
                    </button>
                  </td>
                </tr>
              ))
            ) : (
              <tr>
                <td colSpan="5" className="py-4 px-4 text-center text-gray-500">No activities logged.</td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {showAddActivityModal && (
        <ActivityModal
          onClose={() => setShowAddActivityModal(false)}
          onSubmit={editingActivity ? updateActivity : addActivity}
          initialData={editingActivity}
        />
      )}
      {showDeleteConfirm && (
        <ConfirmationModal
          message="Are you sure you want to delete this activity?"
          onConfirm={confirmDeleteActivity}
          onCancel={cancelDeleteActivity}
        />
      )}
    </section>
  );
};

// Activity Log Add/Edit Modal
const ActivityModal = ({ onClose, onSubmit, initialData }) => {
  const [activityDate, setActivityDate] = useState(initialData?.activityDate || '');
  const [type, setType] = useState(initialData?.type || 'Call');
  const [associatedWith, setAssociatedWith] = useState(initialData?.associatedWith || '');
  const [description, setDescription] = useState(initialData?.description || '');

  const handleSubmit = (e) => {
    e.preventDefault();
    const activityData = { activityDate, type, associatedWith, description };
    if (initialData) {
      onSubmit(initialData.id, activityData);
    } else {
      onSubmit(activityData);
    }
  };

  return (
    <div className="fixed inset-0 bg-gray-600 bg-opacity-75 flex items-center justify-center z-50 p-4">
      <div className="bg-white rounded-lg shadow-xl w-full max-w-md p-6">
        <h3 className="text-xl font-bold text-gray-800 mb-4 border-b pb-2">{initialData ? 'Edit Activity' : 'Log New Activity'}</h3>
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="activityDate" className="block text-sm font-medium text-gray-700">Date</label>
            <input
              type="date"
              id="activityDate"
              value={activityDate}
              onChange={(e) => setActivityDate(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            />
          </div>
          <div>
            <label htmlFor="type" className="block text-sm font-medium text-gray-700">Type</label>
            <select
              id="type"
              value={type}
              onChange={(e) => setType(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
            >
              {['Call', 'Email', 'Meeting', 'Task', 'Note'].map(t => (
                <option key={t} value={t}>{t}</option>
              ))}
            </select>
          </div>
          <div>
            <label htmlFor="associatedWith" className="block text-sm font-medium text-gray-700">Associated With (Lead/Project Name)</label>
            <input
              type="text"
              id="associatedWith"
              value={associatedWith}
              onChange={(e) => setAssociatedWith(e.target.value)}
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              placeholder="e.g., John Doe - Lead, or Project X"
            />
          </div>
          <div>
            <label htmlFor="description" className="block text-sm font-medium text-gray-700">Description</label>
            <textarea
              id="description"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              rows="3"
              className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2 focus:ring-blue-500 focus:border-blue-500"
              required
            ></textarea>
          </div>
          <div className="flex justify-end space-x-3 mt-6">
            <button
              type="button"
              onClick={onClose}
              className="bg-gray-300 hover:bg-gray-400 text-gray-800 font-bold py-2 px-4 rounded-md shadow-sm transition duration-150 ease-in-out"
            >
              Cancel
            </button>
            <button
              type="submit"
              className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-2 px-4 rounded-md shadow-md transition duration-150 ease-in-out"
            >
              {initialData ? 'Update Activity' : 'Log Activity'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

// Reports Page Component
const ReportsPage = () => {
  const { db, appId, userId } = useContext(AuthContext);
  const [leads, setLeads] = useState([]);
  const [projects, setProjects] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [startDate, setStartDate] = useState('');
  const [endDate, setEndDate] = useState('');
  const [selectedSalesPerson, setSelectedSalesPerson] = useState('All');
  const [selectedContractType, setSelectedContractType] = useState('All');

  useEffect(() => {
    if (!db || !userId) {
      setLoading(false);
      return;
    }

    // Set default date range to last 30 days
    const defaultEndDate = new Date();
    const defaultStartDate = new Date();
    defaultStartDate.setDate(defaultEndDate.getDate() - 30);

    setEndDate(defaultEndDate.toISOString().split('T')[0]);
    setStartDate(defaultStartDate.toISOString().split('T')[0]);

    const leadsCollectionRef = collection(db, `artifacts/${appId}/public/data/leads`);
    const projectsCollectionRef = collection(db, `artifacts/${appId}/public/data/projects`);

    const unsubscribeLeads = onSnapshot(leadsCollectionRef, (snapshot) => {
      const leadsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setLeads(leadsData);
      setLoading(false);
    }, (err) => {
      console.error("Error fetching leads for reports:", err);
      setError("Failed to load leads data for reports.");
      setLoading(false);
    });

    const unsubscribeProjects = onSnapshot(projectsCollectionRef, (snapshot) => {
      const projectsData = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      setProjects(projectsData);
      setLoading(false);
    }, (err) => {
      console.error("Error fetching projects for reports:", err);
      setError("Failed to load projects data for reports.");
      setLoading(false);
    });

    return () => {
      unsubscribeLeads();
      unsubscribeProjects();
    };
  }, [db, appId, userId]);

  // Filter data based on date range, sales person, and contract type
  const filteredLeads = leads.filter(lead => {
    const createdAt = lead.createdAt?.toDate();
    if (!createdAt) return false;
    const isAfterStart = !startDate || createdAt >= new Date(startDate);
    const isBeforeEnd = !endDate || createdAt <= new Date(endDate);
    return isAfterStart && isBeforeEnd;
  });

  const filteredProjects = projects.filter(project => {
    const createdAt = project.createdAt?.toDate();
    if (!createdAt) return false;
    const isAfterStart = !startDate || createdAt >= new Date(startDate);
    const isBeforeEnd = !endDate || createdAt <= new Date(endDate);
    const matchesSalesPerson = selectedSalesPerson === 'All' || project.salesPerson === selectedSalesPerson;
    const matchesContractType = selectedContractType === 'All' || project.contractType === selectedContractType;
    return isAfterStart && isBeforeEnd && matchesSalesPerson && matchesContractType;
  });


  // Data for Leads by Status Pie Chart
  const leadsByStatusData = Object.entries(
    filteredLeads.reduce((acc, lead) => {
      acc[lead.status] = (acc[lead.status] || 0) + 1;
      return acc;
    }, {})
  ).map(([name, value]) => ({ name, value }));

  // Data for Leads Generated Over Time Line Chart
  const leadsOverTime = filteredLeads.reduce((acc, lead) => {
    const date = lead.createdAt?.toDate();
    if (date) {
      const yearMonthDay = `${date.getFullYear()}-${(date.getMonth() + 1).toString().padStart(2, '0')}-${date.getDate().toString().padStart(2, '0')}`;
      acc[yearMonthDay] = (acc[yearMonthDay] || 0) + 1;
    }
    return acc;
  }, {});

  const leadsOverTimeData = Object.keys(leadsOverTime)
    .sort()
    .map(date => ({ name: date, leads: leadsOverTime[date] }));

  // --- Project Report Data ---

  // Project Stage Completion (Bar Chart)
  const projectStageCompletionData = [
    { name: 'Leads Generated', value: filteredProjects.filter(p => p.leadsGenerated).length },
    { name: 'Bills Analysis & Design', value: filteredProjects.filter(p => p.billsAnalysisDesign).length },
    { name: 'Presentation', value: filteredProjects.filter(p => p.presentationCompleted).length },
    { name: 'Data Logging', value: filteredProjects.filter(p => p.dataLoggingCompleted).length },
    { name: 'Commercial Agreement (PPA)', value: filteredProjects.filter(p => p.commercialAgreementPPA).length },
    { name: 'Funding Secured (Closed-Won)', value: filteredProjects.filter(p => p.fundingSecured).length },
  ];

  // Cumulative Project Milestones Over Time (Multi-Line Chart)
  const projectMilestoneMetrics = [
    { key: 'leadsGenerated', name: 'Leads Generated' },
    { key: 'billsAnalysisDesign', name: 'Bills Analysis & Design' },
    { key: 'presentationCompleted', name: 'Presentation' },
    { key: 'dataLoggingCompleted', name: 'Data Logging' },
    { key: 'commercialAgreementPPA', name: 'Commercial Agreement (PPA)' },
    { key: 'fundingSecured', name: 'Funding Secured' },
  ];

  const getCumulativeProjectData = (projectsToProcess) => {
    const cumulativeData = {};
    const sortedProjects = [...projectsToProcess].sort((a, b) => (a.createdAt?.toDate() || 0) - (b.createdAt?.toDate() || 0));

    sortedProjects.forEach(project => {
      const creationDate = project.createdAt?.toDate();
      if (creationDate) {
        const yearMonthDay = `${creationDate.getFullYear()}-${(creationDate.getMonth() + 1).toString().padStart(2, '0')}-${creationDate.getDate().toString().padStart(2, '0')}`;
        if (!cumulativeData[yearMonthDay]) {
          cumulativeData[yearMonthDay] = { name: yearMonthDay };
          projectMilestoneMetrics.forEach(metric => {
            cumulativeData[yearMonthDay][metric.key] = 0;
          });
        }
      }
    });

    const dates = Object.keys(cumulativeData).sort();
    const result = [];
    let currentCumulativeCounts = {};
    projectMilestoneMetrics.forEach(metric => currentCumulativeCounts[metric.key] = 0);

    dates.forEach(date => {
      const dataPoint = { name: date };
      projectMilestoneMetrics.forEach(metric => {
        const countForDay = projectsToProcess.filter(p => {
          const projectCreationDate = p.createdAt?.toDate();
          return projectCreationDate &&
                 `${projectCreationDate.getFullYear()}-${(projectCreationDate.getMonth() + 1).toString().padStart(2, '0')}-${projectCreationDate.getDate().toString().padStart(2, '0')}` === date &&
                 p[metric.key];
        }).length;
        currentCumulativeCounts[metric.key] += countForDay;
        dataPoint[metric.key] = currentCumulativeCounts[metric.key];
      });
      result.push(dataPoint);
    });
    return result;
  };

  const finalCumulativeProjectData = getCumulativeProjectData(filteredProjects);

  // Data for Sales Funnel Analysis
  const salesFunnelData = [
    { name: 'Initial Lead', value: filteredProjects.length, color: '#4CAF50' }, // All projects start here
    { name: 'Bills Analysis & Design', value: filteredProjects.filter(p => p.billsAnalysisDesign).length, color: '#2196F3' },
    { name: 'Presentation Completed', value: filteredProjects.filter(p => p.presentationCompleted).length, color: '#FFC107' },
    { name: 'Data Logging', value: filteredProjects.filter(p => p.dataLoggingCompleted).length, color: '#FF9800' },
    { name: 'Commercial Agreement (PPA)', value: filteredProjects.filter(p => p.commercialAgreementPPA).length, color: '#9C27B0' },
    { name: 'Funding Secured (Closed-Won)', value: filteredProjects.filter(p => p.fundingSecured).length, color: '#F44336' },
  ];


  // Get unique sales persons and contract types for filters
  const uniqueSalesPersons = ['All', ...new Set(projects.map(p => p.salesPerson).filter(Boolean))];
  const uniqueContractTypes = ['All', ...new Set(projects.map(p => p.contractType).filter(Boolean))];


  if (loading) {
    return (
      <section className="bg-white p-6 rounded-lg shadow-md mb-8">
        <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Reports</h2>
        <p className="text-gray-600">Loading reports data...</p>
      </section>
    );
  }

  if (error) {
    return (
      <section className="bg-white p-6 rounded-lg shadow-md mb-8">
        <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Reports</h2>
        <p className="text-red-600">Error: {error}</p>
      </section>
    );
  }

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Reports</h2>

      {/* Date and Filter Controls */}
      <div className="mb-6 grid grid-cols-1 md:grid-cols-3 gap-4 items-end">
        <div>
          <label htmlFor="startDate" className="block text-sm font-medium text-gray-700">Start Date:</label>
          <input
            type="date"
            id="startDate"
            value={startDate}
            onChange={(e) => setStartDate(e.target.value)}
            className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2"
          />
        </div>
        <div>
          <label htmlFor="endDate" className="block text-sm font-medium text-gray-700">End Date:</label>
          <input
            type="date"
            id="endDate"
            value={endDate}
            onChange={(e) => setEndDate(e.target.value)}
            className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2"
          />
        </div>
        <div>
          <label htmlFor="salesPersonFilter" className="block text-sm font-medium text-gray-700">Sales Person:</label>
          <select
            id="salesPersonFilter"
            value={selectedSalesPerson}
            onChange={(e) => setSelectedSalesPerson(e.target.value)}
            className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2"
          >
            {uniqueSalesPersons.map(person => (
              <option key={person} value={person}>{person}</option>
            ))}
          </select>
        </div>
        <div>
          <label htmlFor="contractTypeFilter" className="block text-sm font-medium text-gray-700">Contract Type:</label>
          <select
            id="contractTypeFilter"
            value={selectedContractType}
            onChange={(e) => setSelectedContractType(e.target.value)}
            className="mt-1 block w-full border border-gray-300 rounded-md shadow-sm p-2"
          >
            {uniqueContractTypes.map(type => (
              <option key={type} value={type}>{type}</option>
            ))}
          </select>
        </div>
      </div>


      {/* Leads Reports */}
      <h3 className="text-xl font-bold text-gray-700 mb-4 mt-6 border-b pb-2">Leads Reports</h3>
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8 mb-8">
        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Leads by Status</h4>
          {leadsByStatusData.length > 0 ? (
            <ResponsiveContainer width="100%" height={300}>
              <PieChart>
                <Pie
                  data={leadsByStatusData}
                  dataKey="value"
                  nameKey="name"
                  cx="50%"
                  cy="50%"
                  outerRadius={100}
                  fill="#8884d8"
                  label
                >
                  {/* Add different colors for each slice */}
                  {leadsByStatusData.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={`hsl(${index * 60}, 70%, 50%)`} />
                  ))}
                </Pie>
                <Tooltip />
                <Legend />
              </PieChart>
            </ResponsiveContainer>
          ) : (
            <p className="text-gray-500 text-center">No leads data available for this chart with current filters.</p>
          )}
        </div>

        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Leads Generated Over Time</h4>
          {leadsOverTimeData.length > 0 ? (
            <ResponsiveContainer width="100%" height={300}>
              <LineChart
                data={leadsOverTimeData}
                margin={{ top: 5, right: 30, left: 20, bottom: 5 }}
              >
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis dataKey="name" />
                <YAxis allowDecimals={false} />
                <Tooltip />
                <Legend />
                <Line type="monotone" dataKey="leads" stroke="#82ca9d" activeDot={{ r: 8 }} />
              </LineChart>
            </ResponsiveContainer>
          ) : (
            <p className="text-gray-500 text-center">No leads data available for this chart with current filters.</p>
          )}
        </div>
      </div>

      {/* Projects Reports */}
      <h3 className="text-xl font-bold text-gray-700 mb-4 mt-6 border-b pb-2">Sales Progress (Projects) Reports</h3>
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Project Stage Completion</h4>
          {projectStageCompletionData.length > 0 && filteredProjects.length > 0 ? (
            <ResponsiveContainer width="100%" height={300}>
              <BarChart
                data={projectStageCompletionData}
                margin={{ top: 5, right: 30, left: 20, bottom: 5 }}
              >
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis dataKey="name" interval={0} angle={-30} textAnchor="end" height={80} />
                <YAxis allowDecimals={false} />
                <Tooltip />
                <Legend />
                <Bar dataKey="value" fill="#8884d8" />
              </BarChart>
            </ResponsiveContainer>
          ) : (
            <p className="text-gray-500 text-center">No project data available for this chart with current filters.</p>
          )}
        </div>

        <div className="bg-blue-50 p-5 rounded-lg shadow-sm">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Cumulative Project Milestones Over Time</h4>
          {finalCumulativeProjectData.length > 0 ? (
            <ResponsiveContainer width="100%" height={300}>
              <LineChart
                data={finalCumulativeProjectData}
                margin={{ top: 5, right: 30, left: 20, bottom: 5 }}
              >
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis dataKey="name" />
                <YAxis allowDecimals={false} />
                <Tooltip />
                <Legend />
                {projectMilestoneMetrics.map((metric, index) => (
                  <Line
                    key={metric.key}
                    type="monotone"
                    dataKey={metric.key}
                    stroke={`hsl(${index * 60 + 120}, 70%, 50%)`} // Different colors for each line
                    name={metric.name}
                    activeDot={{ r: 8 }}
                  />
                ))}
              </LineChart>
            </ResponsiveContainer>
          ) : (
            <p className="text-gray-500 text-center">No project data available for this chart with current filters.</p>
          )}
        </div>

        {/* New Sales Funnel Chart */}
        <div className="bg-blue-50 p-5 rounded-lg shadow-sm lg:col-span-2">
          <h4 className="text-lg font-semibold text-blue-800 mb-4">Sales Funnel Analysis</h4>
          {salesFunnelData.every(data => data.value === 0) ? (
            <p className="text-gray-500 text-center">No projects in the pipeline for this funnel view with current filters.</p>
          ) : (
            <ResponsiveContainer width="100%" height={350}>
              <BarChart
                layout="vertical"
                data={salesFunnelData.filter(d => d.value > 0)} // Only show stages with projects
                margin={{ top: 20, right: 30, left: 20, bottom: 5 }}
                barCategoryGap="10%" // Adjust gap to make bars look distinct
              >
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis type="number" allowDecimals={false} />
                <YAxis type="category" dataKey="name" width={150} />
                <Tooltip />
                <Legend />
                <Bar dataKey="value" fill="#8884d8">
                  {
                    salesFunnelData.filter(d => d.value > 0).map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.color} />
                    ))
                  }
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          )}
        </div>
      </div>
    </section>
  );
};
// Add Cell for PieChart to provide different colors


// AI Agent Page Component
const AIAgentPage = () => {
  const [messages, setMessages] = useState([]);
  const [input, setInput] = useState('');
  const [isSending, setIsSending] = useState(false);

  const handleSendMessage = async () => {
    if (input.trim() === '') return;

    const userMessage = { sender: 'user', text: input };
    setMessages((prevMessages) => [...prevMessages, userMessage]);
    setInput('');
    setIsSending(true);

    try {
      let chatHistory = [];
      // Only send the last few messages to keep context manageable
      const recentMessages = messages.slice(-5); // Get last 5 messages for context
      recentMessages.forEach(msg => {
        chatHistory.push({ role: msg.sender === 'user' ? 'user' : 'model', parts: [{ text: msg.text }] });
      });
      chatHistory.push({ role: "user", parts: [{ text: input }] });

      const payload = { contents: chatHistory };
      const apiKey = ""; // Canvas will provide this at runtime
      const apiUrl = `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=${apiKey}`;

      const response = await fetch(apiUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload)
      });

      const result = await response.json();

      if (result.candidates && result.candidates.length > 0 &&
          result.candidates[0].content && result.candidates[0].content.parts &&
          result.candidates[0].content.parts.length > 0) {
        const aiResponseText = result.candidates[0].content.parts[0].text;
        setMessages((prevMessages) => [...prevMessages, { sender: 'ai', text: aiResponseText }]);
      } else {
        setMessages((prevMessages) => [...prevMessages, { sender: 'ai', text: 'Sorry, I could not get a response from the AI.' }]);
        console.error("AI response structure unexpected:", result);
      }
    } catch (error) {
      console.error("Error communicating with AI:", error);
      setMessages((prevMessages) => [...prevMessages, { sender: 'ai', text: 'There was an error connecting to the AI. Please try again.' }]);
    } finally {
      setIsSending(false);
    }
  };

  return (
    <section className="bg-white p-6 rounded-lg shadow-md mb-8 flex flex-col h-[70vh]">
      <h2 className="text-2xl font-bold text-gray-700 mb-6 border-b pb-3">Gemini AI Assistant</h2>
      <div className="flex-1 overflow-y-auto p-4 border border-gray-200 rounded-md mb-4 bg-gray-50">
        {messages.length === 0 && (
          <p className="text-gray-500 text-center mt-10">Ask me anything!</p>
        )}
        {messages.map((msg, index) => (
          <div key={index} className={`mb-3 ${msg.sender === 'user' ? 'text-right' : 'text-left'}`}>
            <span className={`inline-block p-3 rounded-lg max-w-[70%] ${
              msg.sender === 'user' ? 'bg-blue-500 text-white' : 'bg-gray-200 text-gray-800'
            }`}>
              {msg.text}
            </span>
          </div>
        ))}
        {isSending && (
          <div className="text-left mb-3">
            <span className="inline-block p-3 rounded-lg bg-gray-200 text-gray-800 animate-pulse">
              Typing...
            </span>
          </div>
        )}
      </div>
      <div className="flex">
        <input
          type="text"
          value={input}
          onChange={(e) => setInput(e.target.value)}
          onKeyPress={(e) => { if (e.key === 'Enter' && !isSending) handleSendMessage(); }}
          placeholder="Type your message here..."
          className="flex-1 p-3 border border-gray-300 rounded-l-md focus:ring-blue-500 focus:border-blue-500"
          disabled={isSending}
        />
        <button
          onClick={handleSendMessage}
          className="bg-blue-600 hover:bg-blue-700 text-white font-bold py-3 px-6 rounded-r-md shadow-md transition duration-300 ease-in-out transform hover:scale-105"
          disabled={isSending}
        >
          Send
        </button>
      </div>
      <p className="text-xs text-gray-500 mt-2">
        Note: The AI agent is a general assistant and does not have direct access to your live CRM data for security and privacy reasons.
      </p>
    </section>
  );
};


export default App;
