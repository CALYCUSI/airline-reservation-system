document.addEventListener("DOMContentLoaded", () => {
  console.log("JavaScript loaded!");

  const forms = document.querySelectorAll("form");
  forms.forEach(form => {
    form.addEventListener("submit", (e) => {
      alert("Form submitted!");
    });
  });
});