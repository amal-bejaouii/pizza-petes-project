import "./App.css";

import Header from "./compenant/header/header";
import Acceuil from "./compenant/acceuil/acceuil";
import Footer from "./compenant/footer/footer";
import Signup from "./compenant/signup/signup";
import Login from "./compenant/Login/Login";
import PizzaList from "./compenant/PizzaList";
import EspacePersonnel from "./compenant/EspacePersonnel/EspacePersonnel";

import { Routes, Route } from "react-router-dom";

function HomePage() {
  return (
    <div className="app">
      <section className="hero">
        <div className="hero-overlay"></div>

        <Header />
        <Acceuil />
      </section>

      <PizzaList />
      <Footer />
    </div>
  );
}

function App() {
  return (
    <Routes>

      <Route path="/" element={<HomePage />} />

      <Route path="/signup" element={<Signup />} />

      <Route path="/login" element={<Login />} />

      <Route
        path="/espace-personnel"
        element={<EspacePersonnel />}
      />

    </Routes>
  );
}

export default App;